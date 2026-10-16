//--------------------------------
// LoadVT - Read video tracker file
//
// ADR 2021
// Reads in video records stored by cheetah.
//
// Version 0.1
// MEX File
//
// inputs --
//		fn: filename
// outputs --
//		ts: timestamps
//      F: 640 x 480 frames
// Status:
//
//------------------------------------

#include <stdlib.h>
#include <stdio.h>
#include <math.h>
#include <string.h>

#include "mex.h"
#include <matrix.h>

const int nPointsPerFrame = 400;


#pragma pack(1) // necessary for correct alignment of VideoRec
struct VideoRec {
    short nstx; // should be 800 as from the DCDCB
    short nid; // should be 0x1000 or 0x1001 as from the DCDCB
    short ndata_size; // should be 800 as from the DCDCB
    __int64 qwTimeStamp; // TS
    __int32 dnPoints[nPointsPerFrame]; // the points with color bit values x&y
    short ncrc; // as from the dcdcb
    __int32 nextracted_x; // from nlx extraction algorithm
    __int32 nextracted_y; // from nlx extraction algorithm
    __int32 nextracted_angle; // from nlx extraction algorithm
    __int32 targets[50]; // colored targets with same format as the points
};

const unsigned int VREC_LU_MASK = 0x8000; //luminance mask
const unsigned int VREC_RR_MASK = 0x4000; //pure & raw RGB masks
const unsigned int VREC_RG_MASK = 0x2000;
const unsigned int VREC_RB_MASK = 0x1000;
const unsigned int VREC_PR_MASK = 0x40000000;
const unsigned int VREC_PG_MASK = 0x20000000;
const unsigned int VREC_PB_MASK = 0x10000000;
const unsigned int VREC_RS_MASK = 0x80000000; //reserved bit mask
const unsigned int VREC_X_MASK = 0x00000FFF; //x value mask
const unsigned int VREC_Y_MASK = 0x0FFF0000; //y val
const unsigned int VREC_Y_SHFT = 16;

const double version = 0.1;


//---------------------------------------------
// Library functions
inline bool STREQ(const char *a, const char *b)
{
    if (strcmp(a,b)==0) return true; else return false;
}



// ReadHeader -- Reads Neuralynx header
bool ReadHeader(FILE *fp)
{
    char buffer[16385];
    rewind(fp);
    fread(buffer, 1, 16384, fp);
    if (strncmp(buffer, "########", 8))				// not equal
    {rewind(fp);return false;}
    return true;
    
}

//----------------------------------------------
__int32 getX(__int32 target) {return (target & VREC_X_MASK);}
__int32 getY(__int32 target) {return ((target & VREC_Y_MASK) >> VREC_Y_SHFT);}
__int32 getR(__int32 target) {return (target & VREC_RR_MASK);}
__int32 getG(__int32 target) {return (target & VREC_RG_MASK);}
__int32 getB(__int32 target) {return (target & VREC_RB_MASK);}

void XYP(
        VideoRec &curframe,				  // inputs
        double *pointsX, double *pointsY) // outputs
{    
    for (int iP = 0; iP<nPointsPerFrame; iP++) {
        pointsX[iP] = (float) getX(curframe.dnPoints[iP]);
        pointsY[iP] = (float) getY(curframe.dnPoints[iP]);
    }
}


/*-----------------------------------
 * main MEX function
 * -----------------------------------*/
void mexFunction(
        int nOUT, mxArray *pOUT[],
        int nINP, const mxArray *pINP[])
{
    
    double *ts = NULL, *px = NULL, *py = NULL;
    struct VideoRec curframe;
    
    /* check number of arguments: expects 2 inputs, 1 output */
    if (nINP != 1)
        mexErrMsgTxt("Call with filename as inputs.");
    if (nOUT != 3)
        mexErrMsgTxt("Call as [T, PX, PY]=NLX_frame_Convert(fn).");
    
    // open input
    if (!mxIsChar(pINP[0])) mexErrMsgTxt("Input must be a string.");
    char *fn_in = mxArrayToString(pINP[0]);
    FILE *fp = fopen(fn_in, "rb");
    if (!fp) mexErrMsgTxt("Cannot open input file.");
    
    // Find nFrames
    ReadHeader(fp);
    long postHeaderPos = ftell(fp);     // beginnig of file after header (if any)
    fseek(fp,0,SEEK_END);                     // goto end of file
    int nFrames = (ftell(fp) - postHeaderPos)/sizeof(struct VideoRec);
    fseek(fp,postHeaderPos,SEEK_SET);
    
    // Allocate outputs
    ts = mxGetPr(pOUT[0] = mxCreateDoubleMatrix(1, nFrames, mxREAL));
    px = mxGetPr(pOUT[1] = mxCreateDoubleMatrix(nPointsPerFrame, nFrames, mxREAL));
    py = mxGetPr(pOUT[2] = mxCreateDoubleMatrix(nPointsPerFrame, nFrames, mxREAL));
        
    // Read records
    for (int iFrame=0; iFrame < nFrames; iFrame++) {
        // read next record
        fread(&curframe, sizeof(curframe), 1, fp);
        
        // get x,y,phi
        ts[iFrame] = (double) curframe.qwTimeStamp/1.0;        
        XYP(curframe, px + iFrame*nPointsPerFrame, py + iFrame * nPointsPerFrame);
    }
    
    // Close I/O files
    if (fp) fclose(fp);
    mxFree(fn_in);
}