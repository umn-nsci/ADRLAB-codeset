/* SaveSpikes.c 
 *
 * Detects + extracts spikes from bandpassed signals from a multielectrode
 * sensor (eg a Tetrode or stereotrode).  Also aligns the spikes to their
 * peak using cubic spline interpolation
 *
 * USAGE
 *
 *   SaveSpikes(SpikesOutFname, S, T, threshs, WindowSize, WindowOffset)
 *
 * Compile with:
 *
 *   mex SaveSpikes.c
 *
 * INPUT
 *  SpikesOutFname - string containing filename to save spikes file to
 *  S - Nsamples-by-Nchannels matrix containing bandpassed data
 *  T - Nsamples-length vector of aligned time
 *  threshs - Nchannels-length vector w/ spike threshold for each channel
 *  WindowSize - size of the spike window to extract
 *  WindowOffset - number of samples before spike crosses threshold to 
 *      begin the window
 *
 * Mar 2017
 * Brendan Hasz
 * haszx010@umn.edu
 * David Redish Lab, University of Minnesota Twin Cities
 *
 * This is a MEX file for MATLAB.
*/

#include "mex.h"
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#define debugPrintf(S) {mexPrintf(S); mexEvalString("drawnow");} 
#define assert(T,S) if (!(T)) {debugPrintf(S); return;}

// Settings
#define jitterPre 3
#define jitterPost 3
#define RES 32 //alignment resolution

// Function definitions:
void SaveSpikesC(char *, double *, unsigned int, unsigned int, double *, 
        double *, unsigned int, unsigned int);
unsigned int GetSpikeTimes(double *, unsigned int, double, unsigned int,
        unsigned int, unsigned int *);
void CollateSpikeTimes(unsigned int, unsigned int *, unsigned int **, 
        unsigned int *, unsigned int *);
void ExtractSpikes(double *, unsigned int, unsigned int, unsigned int,
        unsigned int *, unsigned int, unsigned int, double *);
void splineInterpolateSpikes(double *, unsigned int, unsigned int,
        unsigned int, unsigned int, unsigned int,
        unsigned int, double, double *);

/* 
 * MATLAB MEX FUNCTION 
 * SaveSpikes(SpikesOutFname, S, T, threshs, WindowSize, WindowOffset)
 */
void mexFunction( int nlhs, mxArray *plhs[], 
                  int nrhs, const mxArray * prhs[])
{
    // Declare variables and array pointers
    char * SpikesOutFname;
    double * S;
    unsigned int Ns, Nc;
    double * T;
    double * threshs;
    unsigned int WS, WO;
    const mwSize * dims;
        
    // Get input from matlab
    SpikesOutFname = mxArrayToString(prhs[0]); //Output .spikes filename
    S = mxGetPr(prhs[1]);   // Bandpassed samples
    dims = mxGetDimensions(prhs[1]);
    Ns = dims[0];  //number of (data) points per spike per channel
    Nc = dims[1];  //number of channels
    T = mxGetPr(prhs[2]);       // Aligned time
    threshs = mxGetPr(prhs[3]); // Spike thresholds
    WS = (unsigned int) mxGetScalar(prhs[4]);   // Spike window
    WO = (unsigned int) mxGetScalar(prhs[5]); // size and offset
        
    // Extract the spikes with the C function
    SaveSpikesC(SpikesOutFname, S, Ns, Nc, T, threshs, WS, WO);
        
}


/* SaveSpikesC

Detects spikes from spike-filtered signals, cubic spline interpolates, 
  extracts the spike waveforms and saves them to a spike file.

INPUT
    fname - desired output filename of spikes file
    S - Nsamples-by-Nchannels array containing spike-filtered signals
    Ns - Number of samples in S and T
    Nc - Number of channels in S
    T - Time vector (of length Ns)
    threshs - Vector of spike thresholds for each channel (length Nc)
    WS - Window size (in samples)
    WO - Window start offset relative to spike threshold crossing
 
OUTPUT
    Saves spike waveforms to 'fname' as a spike file.
*/
void SaveSpikesC(char *fname, double * S, unsigned int Ns, unsigned int Nc,
        double * T, double * threshs, unsigned int WS, unsigned int WO)
{
    // Declare Variables
    unsigned int ** stc;
    unsigned int * nsc;
    unsigned int * st;
    double * spikes;
    double * spikesI;
    int16_t * spikesI_int16;
    unsigned int ns;
    unsigned int i;
    uint32_t num_spikes, totalSpikes;
    uint16_t num_chans, win_len;
    double * stDouble;
    FILE * fid;
    double con_fac;
            
    // Allocate
    stc = malloc(Nc*sizeof(unsigned int *)); //pointers spiketime vectors
    assert(stc, "Could not allocate vector for per-channel spike times.\n");
    nsc = malloc(Nc*sizeof(unsigned int)); //num of spikes for each channel
    assert(nsc, "Could not allocate vector for number of spikes for each channel.\n");
    st = malloc(Ns*sizeof(unsigned int)); //spiketimes in total (can't be more than 1/sample!)
    assert(st, "Could not allocate vector for collated spike times.\n"); 
    for (i=0; i<Nc; i++) { //vector of spiketimes for each channel
        // max possible # of spikes that can be detected by GetSpikeTimes
        stc[i] = malloc(Ns/WO*sizeof(unsigned int));
        assert(stc[i], "Could not allocate single-channel spiketime vector.\n"); 
    } 
    
    // Get spiketimes from each channel individually
    totalSpikes = 0;
    for (i=0; i<Nc; i++) {
		//mexPrintf("    Channel %d/%d ", i+1, (int) Nc); mexEvalString("drawnow");
        nsc[i] = GetSpikeTimes(&S[Ns*i], Ns, threshs[i], WS, WO, stc[i]);
        //mexPrintf("detected %d spikes\n", (int) nsc[i]); mexEvalString("drawnow");
        totalSpikes += nsc[i];
    }
    assert(totalSpikes>0, "Did not detect any spikes!\n"); 
	
    // Collate spike times across channels
    CollateSpikeTimes(Nc, nsc, stc, &ns, st);
    //mexPrintf("Detected %d spikes\n", (int) ns); mexEvalString("drawnow");
    
    // Clean up per-channel spiketime vectors
    for (i=0; i<Nc; i++) {
        free(stc[i]);
    }
            
    // Allocate space for spike waveforms
    spikes = malloc(ns*Nc*WS*sizeof(double));
    assert(spikes, "Cannot allocate space for spike waveforms."); 
        
    // Extract spike waveforms
    ExtractSpikes(S, Ns, Nc, ns, st, WS, WO, spikes);
    
    // Spline-interpolate the spikes
    spikesI = malloc(ns*Nc*WS*sizeof(double));
    assert(spikesI, "Cannot allocate space for interpolated spike waveforms.");
    splineInterpolateSpikes(spikes, WS, Nc, ns, WO-jitterPre, WO+jitterPost,
        WO, RES, spikesI);
    free(spikes); //don't need this anymore
    
    // Convert spike indexes to timestamps
    stDouble = malloc(ns*sizeof(double));
    assert(stDouble, "Cannot allocate vector for spike times as doubles.\n");
    for (i=0; i<ns; i++) {
        stDouble[i] = T[st[i]]; //index the double values
    }
    
    // Convert waveform values to int16s (and original Intan scale)
    con_fac = -1.0/0.195; //conversion factor to original Intan scale
    spikesI_int16 = malloc(ns*Nc*WS*sizeof(int16_t));
    assert(spikesI, "Cannot allocate space for int16 version of interpolated spike waveforms.");
    for (i=0; i<ns*Nc*WS; i++) {
        spikesI_int16[i] = (int16_t) (spikesI[i] * con_fac);
    }

    // Write the spikes to file
    num_spikes = (uint32_t) ns;
    num_chans = (uint16_t) Nc;
    win_len = (uint16_t) WS;
    fid = fopen(fname, "wb");
    fwrite(&num_spikes, sizeof(uint32_t), 1, fid); //number of spikes
    fwrite(&num_chans, sizeof(uint16_t), 1, fid); //number of channels
    fwrite(&win_len, sizeof(uint16_t), 1, fid); //num samples per window
    fwrite(stDouble, sizeof(double), ns, fid); //write spiketimes
    fwrite(spikesI_int16, sizeof(int16_t), ns*Nc*WS, fid); //waveforms
    fclose(fid);
    mexPrintf("    Wrote %d spikes to %s\n", (int) ns, fname); 
    mexEvalString("drawnow");
    
    // Clean up
    free(st);
    free(stc);
    free(nsc);
    free(spikesI);
    free(spikesI_int16);
    free(stDouble);
    
}


/* GetSpikeTimes

Finds spike times for a single channel

INPUT
    S - the spike-filtered signal
    N - length of S
    thresh - threshold to use for spike detection
    WS - window size
    WO - window start offset relative to spike thershold crossing
    st - pointer to array in which to store spiketimes

OUTPUT
    sta - Will set to point to array of spiketimes
    Returns number of spikes detected
*/
unsigned int GetSpikeTimes(double * S, unsigned int N, double thresh, 
        unsigned int WS, unsigned int WO, unsigned int * st)
{
    // Declare variables
    unsigned int i, ns;
        
    // Find spiketimes
    ns = 0; //number of spikes detected
    for (i=WO; i<N-WS; i++) { //walk through signal,
        if (S[i-1]<thresh && S[i]>=thresh) { //threshold crossing (only in positive dir)
            st[ns++] = i; //save spiketime and increment spike counter
            i += WO; //advance ~0.5 ms
        }
    }
    
    return ns; //return number of spikes
}


/* CollateSpikeTimes

Collate spiketimes from multiple channels

INPUT
    nch - number of channels
    nsc - number of spikes per channel (nch-length vector)
    stc - the spiketimes for each channel

OUTPUT
    nst - Number of Spikes in Total after collation
    stt - the SpikeTimes in Total after collation
*/
void CollateSpikeTimes(unsigned int nch, unsigned int * nsc, 
        unsigned int ** stc, unsigned int * nst, unsigned int * stt)
{

    // Declare variables
    unsigned int i, donesum, ns, jitter, mst;
    unsigned int * inds;
        
    // Initialize and allocate
    ns = 0; //number of spikes
    jitter = 5; //jitter allowed between threshold crossings (# samples)
    inds = calloc(nch, sizeof(unsigned int)); //current spike indexes
    donesum = 0; //number of channels which are finished
    
    // Collate the spikes
    while (donesum < nch) { //while spikes are left to collate,

        // Find min spiketime
        mst = -1; //set min spiketime to a large value
        for (i=0; i<nch; i++) { //find min spiketime
            if (inds[i]<nsc[i]) { //if this chan hasn't reached end of list
                if ( stc[i][inds[i]]  < mst ) { //earliest st so far?
                    mst = stc[i][inds[i]]; //keep it as the min
                }
            }
        }

        // Add minimum spike time to list and increment ns
        stt[ns++] = mst;

        // Find all spikes w/i jitter of min spike time
        for (i=0; i<nch; i++) {
            if (inds[i]<nsc[i]) { //if this chan hasn't reached end of list
                if ( stc[i][inds[i]] < mst + jitter ) { //next w/i jitter?
                    inds[i]++; //increment this channel's spike index
                }
            }
        }

        // Count chans which have reached the end of their spiketime lists
        donesum = 0;
        for (i=0; i<nch; i++) {
            if (inds[i]>=nsc[i]) { //if this channel HAS reached end,
                donesum++; //increment count of done channels
            }
        }
    }

    // Set the values to return
    *nst = ns; //number of spikes
    free(inds); //also free the inds array

}


/* ExtractSpikes

Cuts out spikes from a multichannel signal.

INPUT
    S - the multichannel signal
    Nsa - number of samples in S
    Nc - number of channels
    Nsp - number of spikes
    st - vector of spike times
    WS - length of the spike window
    WO - window start offset relative to spike thershold crossing

OUTPUT
    spikes - writes extracted spike waveforms to here w/ following format:
        spike1 channel1 sample1
        spike1 channel1 sample2
        ...
        spike1 channel1 sampleN
        spike1 channel2 sample1
        ...
        spike1 channelN sampleN
        spike2 channel1 sample1
        ...
        spikeN channelN sampleN
*/
void ExtractSpikes(double * S, unsigned int Nsa, unsigned int Nc,   
        unsigned int Nsp, unsigned int * st, unsigned int WS, 
        unsigned int WO, double * spikes)
{
    // Declare variables
    unsigned int i, c, s, os, sos;

    // Extract the spikes
    for (s=0; s<Nsp; s++) { //for each spike,
        for (c=0; c<Nc; c++) { //for each channel,
            os = s*Nc*WS+c*WS; //offset in spikes
            sos = Nsa*c+st[s]-WO; //offset in S
            for (i=0; i<WS; i++) { //for each sample in the spike window
                spikes[os+i] = S[sos+i]; //copy sample
            }
        }
    }
}


/* spline

Solves 2nd derivatives for spline interpolation.
    
INPUT
    x - vector of x values
    y - vector of y values
    n - length of the x and y vectors (num. samples)

OUTPUT
    y2 - vector of 2nd derivs
*/
void spline(double x[], double y[], unsigned int n, double y2[])
{
    unsigned int i, k;
    double p, qn, sig, un;
    double * u;
    u = malloc((n-1)*sizeof(double));
    y2[0]=u[0]=0.0; //"natural" boundaries (zero 2nd deriv @ edges)
    for (i=1; i<n-1; i++) { //decomposition loop
        sig = (x[i]-x[i-1])/(x[i+1]-x[i-1]);
        p = sig*y2[i-1]+2.0;
        y2[i] = (sig-1.0)/p;
        u[i] = (y[i+1]-y[i])/(x[i+1]-x[i]) - (y[i]-y[i-1])/(x[i]-x[i-1]);
        u[i] = (6.0*u[i]/(x[i+1]-x[i-1])-sig*u[i-1])/p;
    }
    y2[n-1]=qn=un=0.0; //"natural" boundaries (zero 2nd deriv @ edges)
    for (k=n-2; k>0; k--) { //backsubstitution loop
        y2[k] = y2[k]*y2[k+1]+u[k];
    }
    y2[0] = y2[0]*y2[1]+u[0]; //since "k>=0" won't stop the loop w/ an unsigned int!
    free(u);
}


/* splint

Finds y-val using spline interpolation.
    
INPUT
    x - vector of x values
    y - vector of y values
    y2 - allocated array to store 2nd derivs
    klo - xo must be between x[klo] and x[klo+1]
	xo - x value at which to interpolate and get y value

OUTPUT
    yo - interpolated value at xo
*/
void splint(double x[], double y[], double y2[], unsigned int klo, 
        double xo, double * yo)
{
    double h, b, a;
    unsigned int khi;
    khi = klo+1;
    h = x[khi]-x[klo];
    a = (x[khi]-xo)/h;
    b = (xo-x[klo])/h;
    *yo=a*y[klo]+b*y[khi]+((a*a*a-a)*y2[klo]+(b*b*b-b)*y2[khi])*(h*h)/6.0;
}
    

/* find_max_offset

Finds offset between the maximum of the original and resampled waveforms.
    
INPUT
    x - vector of x values
    y - vector of y values
    n - length of the x and y vectors (num. samples)
    y2 - allocated array to store 2nd derivs
    minI - min index to search for max
    maxI - max index to search for max

OUTPUT
    dx - x-offset required to put max spline-interpolated value @ 
             point n/2
*/
void find_max_offset(double x[], double y[], unsigned int n, double * y2,
       unsigned int minI, unsigned int maxI, unsigned int desI, double res,
        double * dx)
{
    //Declare variables
    unsigned int i, mi;
    double a, b, c, d, av, bv, cv, dv, min_brack, mv, lh;

    // Find the 2nd derivs
    spline(x, y, n, y2);
    
    // Find the max val (within search range)
    mi=minI; //counter and index of max value
    mv=y[minI]; //max value
    for (i=minI; i<maxI; i++) {
        if (y[i] > mv) {
            mv = y[i]; //store max val and ind
            mi = i;
        }
    }
    
    // Find max val using golden ratio search
    a=x[mi-1]; b=x[mi]; c=x[mi+1]; //x values of initial bracket points
    av=y[mi-1]; bv=y[mi]; cv=y[mi+1]; //y values of initial bracket points
    min_brack = (c-b)/res; //stop after this accuracy is reached
    lh = 1; //largest half (1 for 2nd half, 0 for 1st half)
    while (c-a > min_brack) { //while we haven't reached desired accuracy
        if (lh) { // splitting on the 2nd half
            d = b + (c-b)*0.38197; //find new x val
            splint(x, y, y2, mi+(d>x[mi]?0:-1), d, &dv); //solve interp @ x
            if (dv > bv) { //found new max
                a=b; av=bv; //b is now left bracket
                b=d; bv=dv; //x is now middle
                //lh still = 1
            } else { //didn't find new max
                c=d; cv=dv; //x is now right bracket
                lh = 0; //largest interval is now 1st half
            }
        } else { //splitting on the 1st half
            d = b - (b-a)*0.38197;
            splint(x, y, y2, mi+(d>x[mi]?0:-1), d, &dv); //solve interp @ x
            if (dv > bv) { //found new max
                c=b; cv=bv; //b is now right bracket
                b=d; bv=dv; //x is now middle
                //lh still = 0
            } else { //no new max
                a=d; av=dv; //x is now left bracket
                lh = 1; //largest interval is now 2nd half
            }
        }
    }

    // Find offset of resampled waveform relative to max of non-resampled
    *dx = b-x[desI]; //b is max value, find offset from midpoint
}


/* resamp
  
Resample using a constant offset and spline interpolation

INPUT
    x - x values of original signal
    y - y values of original signal
    n - length of x and y
    dx - offset for resampling (relative to original signal) 
    y2 - allocated array to store 2nd derivs

OUTPUT
    yr - resampled y-values
*/
void resamp(double x[], double y[], unsigned int n, double dx, double * y2,
        double yr[])
{
    // Declare variables
    unsigned int klo, i;

    // Find 2nd derivs
    spline(x, y, n, y2);

    // Do the resampling
    klo = 0;
    for (i=0; i<n; i++) {
        while (x[klo+1]<x[i]+dx && klo<n-2) klo++; //find low bound
        splint(x, y, y2, klo, x[i]+dx, &yr[i]); //resample that point
    }
}


/* splineInterpolateSpikes

Align spikes to peak using cubic spline interpolation

INPUT
    S - array of spike waveforms (Np-by-Nc-by-Ns)
    Np - number of points per spike waveform
    Nc - number of channels
    Ns - number of spikes
    minI - min ind to search for max
    maxI - max ind to search for max
    desI - desired index of max value
    res - resolution for max finding (times normal resolution)
 
OUTPUT
    Si - writes the interpolated spikes here (Np-by-Nc-by-Ns)
*/
void splineInterpolateSpikes(double * S, unsigned int Np, unsigned int Nc,
        unsigned int Ns, unsigned int minI, unsigned int maxI,
        unsigned int desI, double res, double * Si)
{

    // Declare variables
    unsigned int c, ip, is, ic, tso;
    double * Ss; //sum of spike waveforms across all channels
    double * x; //xvals of spike samples
    double dx; //offset
    double * y2;
                        
    // Allocate
    y2 = malloc(Np*sizeof(double)); //to store 2nd derivs
    Ss = malloc(Np*sizeof(double)); //to store sums across channels
    x = malloc(Np*sizeof(double)); //x positions of spike samples
    for (ip=0; ip<Np; ip++) x[ip] = (double) ip; //use sample # as x val
        
    // Do the alignment on each spike
    for (is=0; is<Ns; is++) { //for each spike,

        // Offset in S for this spike
        tso = is*Np*Nc; 
        
        // Sum waveforms across channels
        c = 0; //counter in S
        for (ip=0; ip<Np; ip++) Ss[ip]=0;
        for (ic=0; ic<Nc; ic++) { //for each channel,
            for (ip=0; ip<Np; ip++) {
                Ss[ip] += S[tso+c++]; //sum the waveforms across channel
            }
        }
        
        // Find max interp'd point on the sum
        find_max_offset(x, Ss, Np, y2, minI, maxI, desI, res, &dx);
        
        // Interp each waveform individually using that offset
        for (ic=0; ic<Nc; ic++) { //for each channel,
            resamp(x, S+tso+ic*Np, Np, dx, y2, Si+tso+ic*Np);
            *(Si+tso+ic*Np) = *(Si+tso+ic*Np+1); //set edges to inner val
            *(Si+tso+(ic+1)*Np-1) = *(Si+tso+(ic+1)*Np-2);
        }
    }
        
    // Clean up 
    free(Ss);
    free(x);
    free(y2);
}

