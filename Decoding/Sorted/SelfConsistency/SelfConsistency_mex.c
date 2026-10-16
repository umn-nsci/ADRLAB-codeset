/* SelfConsistency_mex.c
 *
 * Compute the log self-consistency between the activity of an ensemble of 
 * cells and the decoding of that activity using some model.
 *
 * The calling syntax is:
 *
 *      [SC] = SelfConsistency_mex(S, L, PXS)
 *
 * Compile with:
 *
 *      mex SelfConsistency_mex.c
 *
 * INPUT
 *  S - Number of spikes per timebin for each cell (Ntimepoints-by-Ncells)
 *  L - Tuning curves (Nxbins-by-Ncells)
 *  PXS - p(x|S) according to some decoding model (Nxbins-by-Ntimepoints)
 *
 * OUTPUT
 *  SC - the log self-consistency (Ntimepoints-length vector)
 *
 * This is a MEX file for MATLAB.
*/


#include "mex.h"
#include <math.h>
#define debugPrintf(R) {mexPrintf(R); mexEvalString("drawnow");} 


/* MATLAB MEX FUNCTION: [SC] = SelfConsistency_mex(S, L, PXS) */
void mexFunction( int nlhs, mxArray *plhs[], 
                  int nrhs, const mxArray * prhs[])
{
    // Declare variables and array pointers
    double * S; // Spikes per timebin for each cell (Ntimepoints-by-Ncells)
    double * L;  // Tuning curves (Nxbins-by-Ncells)
    double * PXS; // Model's decoding (Nxbins-by-Ntimepoints)
    double * SC;  // Self-consistency (Ntimebins-length vector)
    unsigned int Nt;  // Number of timepoints
    unsigned int Nb;  // Number of stimulus bins
    unsigned int Nc;  // Number of cells
    unsigned int iT, iC, iX; //counters
    double * EL;  // exp(-L)
    double * psx; // per-timepoint per-cell p(s|x)
    double ts, tc;
    unsigned int prmod;
    unsigned int oS, oL, oP; //offsets
    mwSize * dims;
    double ep; //epsilon (some small value)
    ep = 1e-100;
    
    //debugPrintf("Self consistency...   00%%...");
                
    // Ensure correct number of arguments
    if (nrhs != 3) {
        mexErrMsgIdAndTxt("SelfConsistency_mex:InputArgs:Number",
                          "Three inputs required.");
    }
    if (nlhs != 1) {
        mexErrMsgIdAndTxt("SelfConsistency_mex:OutputArgs:Number",
                          "One output required.");
    }

    // Get input from matlab
    S = mxGetPr(prhs[0]);   // Spikes per timebin for each cell
    L = mxGetPr(prhs[1]);   // Tuning curves
    PXS = mxGetPr(prhs[2]); // Model's decoding
    dims = (mwSize *) mxGetDimensions(prhs[0]);
    Nt = (unsigned int) dims[0];    // Number of timepoints
    Nc = (unsigned int) dims[1];    // Number of cells
    dims = (mwSize *) mxGetDimensions(prhs[1]);
    Nb = (unsigned int) dims[0];    // Number of stimulus bins

    // Ensure array sizes are consistent
    if (Nc != (unsigned int) dims[1] ) {  //L should be (Nxbins-by-Ncells)
        mexErrMsgIdAndTxt("SelfConsistency_mex:InputArgs:Size",
                          "2nd Arg (Tuning curve matrix) should be size Nxbins-by-Ncells.");
    }
    dims = (mwSize *) mxGetDimensions(prhs[2]); //PXS should be (Nxbins-by-Ntimepoints)
    if (Nb != (unsigned int) dims[0] ) {
        mexErrMsgIdAndTxt("SelfConsistency_mex:InputArgs:Size",
                          "3rd Arg (model decoding) should be size Nxbins-by-Ntimepoints.");
    }
    if (Nt != (unsigned int) dims[1] ) {
        mexErrMsgIdAndTxt("SelfConsistency_mex:InputArgs:Size",
                          "3rd Arg (model decoding) should be size Nxbins-by-Ntimepoints.");
    }
        
    // Allocate output arrays
    dims[0] = (mwSize) Nt;
    dims[1] = (mwSize) 1;
    plhs[0] = mxCreateNumericArray(2, (const mwSize *) dims, mxDOUBLE_CLASS, mxREAL);
    SC = mxGetPr(plhs[0]);
        
    // Initialize output array to 0
    for (iT=0; iT<Nt; iT++){ //for each time bin,
        SC[iT] = 0.0;
    }
        
    // Pre-compute exp(-L) array
    EL = malloc(Nb*Nc*sizeof(double));
    if (EL == NULL) {
        debugPrintf("ERROR: Out of memory.\n");
        return;
    }
    for (iT=0; iT<(Nb*Nc); iT++){
        EL[iT] = exp(-L[iT]);
    }
        
    // Allocate space for psx
    psx = malloc(Nb*sizeof(double));
    if (psx == NULL) {
        debugPrintf("ERROR: Out of memory.\n");
        return;
    }
        
    // Compute self-consistency
    prmod = Nc/10;
    for (iC=0; iC<Nc; iC++){ //for each cell,
        
        /*
        if (iC % prmod == 0) {
            printf("\b\b\b\b\b\b%.0f%%...", 100*(double) iC / (double) Nc);
            mexEvalString("drawnow");
        }
        */
        
        oS = iC*Nt; //offset in S for this cell
        oL = iC*Nb; //offset in L and EL for this cell
        for (iT=0; iT<Nt; iT++){ //for each time point,
            ts = 0; //sum for normalization
            for (iX=0; iX<Nb; iX++){ //for each stimulus bin,
                psx[iX] = EL[oL+iX]*pow(L[oL+iX], S[oS+iT]);
                ts += psx[iX];
            }
            ts = 1.0/ts; //for efficiency
            tc = 0.0; //consistency of this cell's activity w/ decoding @ this timepoint
            oP = iT*Nb; //offset in PXS
            for (iX=0; iX<Nb; iX++){ //for each stimulus bin,
                tc += (ts*psx[iX]+ep)*(PXS[oP+iX]+ep);
            }
            SC[iT] += log(tc); //this cell's contribution to self consistency @ this timepoint
        }
    }
    
    // Clean up
    free(EL); 
    free(psx); 
    
    //printf("\b\b\b\b\b\b100%%... done.\n");

}
