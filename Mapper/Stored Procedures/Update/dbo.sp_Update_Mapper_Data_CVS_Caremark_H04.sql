CREATE PROCEDURE stage.sp_Update_Mapper_Data_CVS_Caremark_H04 
( 
	@intEmployersID	as int, 
	@intJobsID		as int 
) 
 
AS 
 
/****************************************************************** 
Purpose : This Proc will update coverage dates per the CVS ISD for
		  job 1400 
 
Inputs  : EmployersID 
		  JobID 
 
Returns : None 
 
Authors : Jeremy Gannaway		QC#91134		07/22/2010		 
	      Jeremy Gannaway		QC#120170		03/28/2011
			-Added logic to track changes on the xxxCoverage50 tables			
History: 
 
Notes: 
 
Sample: 

	DECLARE @intEmployersID int 
	DECLARE @intJobsID		int 

	EXEC  sp_Update_Mapper_Data_CVS_Caremark_H04 131, 1400 
*******************************************************************/ 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
DECLARE @intmapErrorCodesID  int 
DECLARE @cErrorTypeDflt   char(1) 
DECLARE @iInternalReviewDflt int 
DECLARE @iExternalReviewDflt int 

DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(200) 
DECLARE @intLogLoadID   int 

DECLARE @dtDefault datetime
SET @dtDefault = '1900-01-01' 

DECLARE @dtNow datetime
SET @dtNow = GETDATE()

SET NOCOUNT ON 
 
SET @varStoredProc = 'sp_Update_Mapper_Data_CVS_Caremark_H04' 
 
/************************************************************************* 
 Get current Load Log ID for this job 
*************************************************************************/ 
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get Load Log ID', 1 
 
/************************************************************************* 
 Update PersonCoverage50 
*************************************************************************/ 
 
SET @varLogMsg = 'Update Dates in PersonCoverage50' 
 
UPDATE PC50 
SET CoverageBeginDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageBeginDate END, 
 
CoverageChangeDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageChangeDate END, 
 
CoverageCostChangeDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageCostChangeDate END, 
 
CoverageEndDate = CASE 
 --BAFF Code 8, Not Option 99
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16, Not Options 99 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18, Not Option 99
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6, Not Option 99 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14, Not Option 99 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE CoverageEndDate END, 
 
TerminationAssignmentDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE TerminationAssignmentDate END, 
 
CarrierTerminationDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE CarrierTerminationDate END, 
 
ProdOptCovTerminationDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE ProdOptCovTerminationDate END
 
FROM PersonCoverage50 PC50 
 INNER JOIN PersonsCampus P50 
 ON P50.[mapJobsID] = PC50.[mapJobsID] AND 
    P50.[mapEmployersID] = PC50.[mapEmployersID] AND 
    P50.[PersonsID] = PC50.[PersonsID] 
 INNER JOIN DataInCVSLOA DI 
 ON P50.[SSN] = DI.[SSN] AND 
	DI.[ErrorFlag] IS NULL 

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/************************************************************************* 
 Mark Changes PersonCoverage50 
*************************************************************************/ 
 
SET @varLogMsg = 'Mark Changes PersonCoverage50' 

UPDATE PC50
SET ChangeFlag = CASE WHEN
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageBeginDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageBeginDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageChangeDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageChangeDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageCostChangeDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageCostChangeDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageEndDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageEndDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.TerminationAssignmentDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.TerminationAssignmentDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CarrierTerminationDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CarrierTerminationDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.ProdOptCovTerminationDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.ProdOptCovTerminationDate, @dtDefault)), 120) 
 THEN PC50.ChangeFlag
 ELSE 'U'
 END
FROM PersonCoverage50 PC50 
	INNER JOIN PersonCoverageCampus PCC
		ON PC50.mapJobsID = PCC.mapJobsID
		AND PC50.mapEmployersID = PCC.mapEmployersID
		AND PC50.PersonsCoverageID = PCC.PersonsCoverageID
		AND PC50.PersonsID = PCC.PersonsID
		AND PC50.ProductsID = PCC.ProductsID
		AND PC50.OptionsID = PCC.OptionsID 		
WHERE PCC.mapEmployersID = @intEmployersID 
 AND PCC.mapJobsID = @intJobsID

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/*************************************************************************
 Update EventID, EventDate, and AssignmentDate for PersonsCoverage50
*************************************************************************/
SET @varLogMsg = 'Update EventID, EventDate, and AssignmentDate for PersonsCoverage50' 
 
UPDATE PC50 
--EventID = 40 for New Coverage Begin Dates
--EventID = 42 for New Coverage End Dates
SET eeEventID = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9502 THEN 42 
  ELSE 40 END
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9510 THEN 42 
  ELSE 40 END
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9508 THEN 42 
  ELSE 40 END
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9504 THEN 42 
  ELSE 40 END
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9536 THEN 42 
  ELSE 40 END
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 ELSE eeEventID END,
--EventDate = Assignment Date = RunDate
EventDate = @dtNow,
AssignmentDate = @dtNow

FROM PersonCoverage50 PC50 
 INNER JOIN PersonsCampus P50 
 ON P50.[mapJobsID] = PC50.[mapJobsID] AND 
    P50.[mapEmployersID] = PC50.[mapEmployersID] AND 
    P50.[PersonsID] = PC50.[PersonsID] 
 INNER JOIN DataInCVSLOA DI 
 ON P50.[SSN] = DI.[SSN] AND 
	DI.[ErrorFlag] IS NULL 
WHERE PC50.[ChangeFlag] = 'U'
 
 
 IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/************************************************************************* 
 Update AppPersonCoverage50 
*************************************************************************/ 
 
SET @varLogMsg = 'Update Dates in AppPersonCoverage50' 
 
UPDATE PC50 
SET CoverageBeginDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageBeginDate END, 
 
CoverageChangeDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageChangeDate END, 
 
CoverageCostChangeDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageCostChangeDate END, 
 
CoverageEndDate = CASE 
 --BAFF Code 8, Not Option 99
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16, Not Options 99 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18, Not Option 99
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6, Not Option 99 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14, Not Option 99 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE CoverageEndDate END, 
 
TerminationAssignmentDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE TerminationAssignmentDate END, 
 
CarrierTerminationDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE CarrierTerminationDate END, 
 
ProdOptCovTerminationDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE ProdOptCovTerminationDate END, 
 
AssignmentDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 ELSE AssignmentDate END, 
 
ChangeFlag = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9502 THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9510 THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9508 THEN PC50.[ChangeFlag]
  ELSE 'U' END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NOT NULL AND PC50.[OptionsID] = 9504 THEN PC50.[ChangeFlag]
  ELSE 'U' END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9536 THEN PC50.[ChangeFlag]
  ELSE 'U' END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 ELSE PC50.[ChangeFlag] END
 
FROM AppPersonCoverage50 PC50 
 INNER JOIN PersonsCampus P50 
 ON P50.[mapJobsID] = PC50.[mapJobsID] AND 
    P50.[mapEmployersID] = PC50.[mapEmployersID] AND 
    P50.[PersonsID] = PC50.[PersonsID] 
 INNER JOIN DataInCVSLOA DI 
 ON P50.[SSN] = DI.[SSN] AND 
	DI.[ErrorFlag] IS NULL 

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/************************************************************************* 
 Mark Changes AppPersonCoverage50 
*************************************************************************/ 
 
SET @varLogMsg = 'Mark Changes AppPersonCoverage50' 

UPDATE PC50
SET ChangeFlag = CASE WHEN
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageBeginDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageBeginDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageChangeDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageChangeDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageCostChangeDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageCostChangeDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageEndDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageEndDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.TerminationAssignmentDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.TerminationAssignmentDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CarrierTerminationDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CarrierTerminationDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.ProdOptCovTerminationDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.ProdOptCovTerminationDate, @dtDefault)), 120) 
 THEN PC50.ChangeFlag
 ELSE 'U'
 END
FROM AppPersonCoverage50 PC50 
	INNER JOIN AppPersonCoverageCampus PCC
		ON PC50.mapJobsID = PCC.mapJobsID
		AND PC50.mapEmployersID = PCC.mapEmployersID
		AND PC50.PersonsCoverageID = PCC.PersonsCoverageID
		AND PC50.PersonsID = PCC.PersonsID
		AND PC50.ProductsID = PCC.ProductsID
		AND PC50.OptionsID = PCC.OptionsID 		
WHERE PCC.mapEmployersID = @intEmployersID 
 AND PCC.mapJobsID = @intJobsID

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/*************************************************************************
 Update EventID, EventDate, and AssignmentDate for AppPersonsCoverage50
*************************************************************************/
SET @varLogMsg = 'Update EventID, EventDate and AssignmentDate for AppPersonsCoverage50' 
 
UPDATE PC50 
--EventID = 40 for New Coverage Begin Dates
--EventID = 42 for New Coverage End Dates
SET eeEventID = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9502 THEN 42 
  ELSE 40 END
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9510 THEN 42 
  ELSE 40 END
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9508 THEN 42 
  ELSE 40 END
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9504 THEN 42 
  ELSE 40 END
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9536 THEN 42 
  ELSE 40 END
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 ELSE eeEventID END,
--EventDate = Assignment Date = RunDate
EventDate = @dtNow,
AssignmentDate = @dtNow 

FROM AppPersonCoverage50 PC50 
 INNER JOIN PersonsCampus P50 
 ON P50.[mapJobsID] = PC50.[mapJobsID] AND 
    P50.[mapEmployersID] = PC50.[mapEmployersID] AND 
    P50.[PersonsID] = PC50.[PersonsID] 
 INNER JOIN DataInCVSLOA DI 
 ON P50.[SSN] = DI.[SSN] AND 
	DI.[ErrorFlag] IS NULL 
WHERE PC50.[ChangeFlag] = 'U'
 
 
 IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/************************************************************************* 
 Update PendingPersCoverage50 
*************************************************************************/ 
 
SET @varLogMsg = 'Update PendingPersCoverage50' 
 
UPDATE PC50 
SET CoverageBeginDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageBeginDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageBeginDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageBeginDate END, 
 
CoverageChangeDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageChangeDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageChangeDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageChangeDate END, 
 
CoverageCostChangeDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SuppADDCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SuppADDCovEffDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[BasCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[BasCovEffDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[BasADDCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[BasADDCovEffDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupSpCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupSpCovEffDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupChCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupChCovEffDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[LTDEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[LTDEffDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[SupCovEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[SupCovEffDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[STD30EffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[STD30EffDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageCostChangeDate 
  WHEN DI.[STD3ZEffDt] IS NULL THEN CoverageCostChangeDate 
  ELSE DI.[STD3ZEffDt] END 
 ELSE CoverageCostChangeDate END, 
 
CoverageEndDate = CASE 
 --BAFF Code 8, Not Option 99
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16, Not Options 99 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18, Not Option 99
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6, Not Option 99 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14, Not Option 99 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CoverageEndDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE CoverageEndDate END, 
 
TerminationAssignmentDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN TerminationAssignmentDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE TerminationAssignmentDate END, 
 
CarrierTerminationDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN CarrierTerminationDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE CarrierTerminationDate END, 
 
ProdOptCovTerminationDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 AND PC50.[OptionsID] <> 9502 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SuppADDCovEndDt] END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[BasCovEndDt]  END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[BasADDCovEndDt] END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 AND PC50.[OptionsID] <> 9510 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupSpCovEndDt]  END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 AND PC50.[OptionsID] <> 9508 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupChCovEndDt]  END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 AND PC50.[OptionsID] <> 9504 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[LTDEndDt] END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 AND PC50.[OptionsID] <> 9536 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[SupCovEndDt]  END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[STD30EndDt] END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN ProdOptCovTerminationDate 
  ELSE DI.[STD3ZEndDt] END 
 ELSE ProdOptCovTerminationDate END, 
 
AssignmentDate = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN AssignmentDate 
  ELSE GETDATE() END 
 ELSE AssignmentDate END, 
 
ChangeFlag = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9502 THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9510 THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9508 THEN PC50.[ChangeFlag]
  ELSE 'U' END 
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NOT NULL AND PC50.[OptionsID] = 9504 THEN PC50.[ChangeFlag]
  ELSE 'U' END 
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NULL THEN PC50.[ChangeFlag] 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NOT NULL AND PC50.[OptionsID] = 9536 THEN PC50.[ChangeFlag]
  ELSE 'U' END 
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NULL THEN PC50.[ChangeFlag] 
  ELSE 'U' END 
 ELSE PC50.[ChangeFlag] END
 
FROM PendingPersCoverage50 PC50 
 INNER JOIN PersonsCampus P50 
 ON P50.[mapJobsID] = PC50.[mapJobsID] AND 
    P50.[mapEmployersID] = PC50.[mapEmployersID] AND 
    P50.[PersonsID] = PC50.[PersonsID] 
 INNER JOIN DataInCVSLOA DI 
 ON P50.[SSN] = DI.[SSN] AND 
	DI.[ErrorFlag] IS NULL 

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/************************************************************************* 
 Mark Changes PendingPersCoverage50 
*************************************************************************/ 
 
SET @varLogMsg = 'Mark Changes PendingPersCoverage50' 

UPDATE PC50
SET ChangeFlag = CASE WHEN
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageBeginDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageBeginDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageChangeDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageChangeDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageCostChangeDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageCostChangeDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CoverageEndDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CoverageEndDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.TerminationAssignmentDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.TerminationAssignmentDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.CarrierTerminationDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.CarrierTerminationDate, @dtDefault)), 120)
 	AND
 CONVERT(varchar(10), CONVERT(datetime, ISNULL(PC50.ProdOptCovTerminationDate, @dtDefault)), 120) 
	= CONVERT(varchar(10), CONVERT(datetime, ISNULL(PCC.ProdOptCovTerminationDate, @dtDefault)), 120) 
 THEN PC50.ChangeFlag
 ELSE 'U'
 END
FROM PendingPersCoverage50 PC50 
	INNER JOIN PendingPersCoverageCampus PCC
		ON PC50.mapJobsID = PCC.mapJobsID
		AND PC50.mapEmployersID = PCC.mapEmployersID
		AND PC50.PersonsCoverageID = PCC.PersonsCoverageID
		AND PC50.PersonsID = PCC.PersonsID
		AND PC50.ProductsID = PCC.ProductsID
		AND PC50.OptionsID = PCC.OptionsID 		
WHERE PCC.mapEmployersID = @intEmployersID 
 AND PCC.mapJobsID = @intJobsID

IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

/*************************************************************************
 Update EventID, EventDate, and AssignmentDate for PendingPersCoverage50
*************************************************************************/
SET @varLogMsg = 'Update EventID, EventDate, and AssignmentDate for PendingPersCoverage50' 
 
UPDATE PC50 
--EventID = 40 for New Coverage Begin Dates
--EventID = 42 for New Coverage End Dates
SET eeEventID = CASE 
 --BAFF Code 8 
 WHEN PC50.[ProductsID] = 2512 THEN CASE 
  WHEN DI.[SuppADDCovEffDt] IS NULL AND DI.[SuppADDCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9502 THEN 42 
  ELSE 40 END
 --BAFF Code 13 
 WHEN PC50.[ProductsID] = 2513 THEN CASE 
  WHEN DI.[BasCovEffDt] IS NULL AND DI.[BasCovEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 7 
 WHEN PC50.[ProductsID] = 2514 THEN CASE 
  WHEN DI.[BasADDCovEffDt] IS NULL AND DI.[BasADDCovEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 16 
 WHEN PC50.[ProductsID] = 2515 THEN CASE 
  WHEN DI.[SupSpCovEffDt] IS NULL AND DI.[SupSpCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9510 THEN 42 
  ELSE 40 END
 --BAFF Code 18 
 WHEN PC50.[ProductsID] = 2516 THEN CASE 
  WHEN DI.[SupChCovEffDt] IS NULL AND DI.[SupChCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9508 THEN 42 
  ELSE 40 END
 --BAFF Code 6 
 WHEN PC50.[ProductsID] = 2517 THEN CASE 
  WHEN DI.[LTDEffDt] IS NULL AND DI.[LTDEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9504 THEN 42 
  ELSE 40 END
 --BAFF Code 14 
 WHEN PC50.[ProductsID] = 2522 THEN CASE 
  WHEN DI.[SupCovEffDt] IS NULL AND DI.[SupCovEndDt] IS NOT NULL AND PC50.[OptionsID] <> 9536 THEN 42 
  ELSE 40 END
 --BAFF Code 70 Option 2 
 WHEN PC50.[ProductsID] = 2520 AND PC50.[OptionsID] = 9595 THEN CASE 
  WHEN DI.[STD30EffDt] IS NULL AND DI.[STD30EndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 --BAFF Code 70 Options 1,3 
 WHEN PC50.[ProductsID] = 2520 AND (PC50.[OptionsID] = 9516 OR PC50.[OptionsID] = 9605) THEN CASE 
  WHEN DI.[STD3ZEffDt] IS NULL AND DI.[STD3ZEndDt] IS NOT NULL THEN 42 
  ELSE 40 END
 ELSE eeEventID END,
--EventDate = Assignment Date = RunDate
EventDate = @dtNow,
AssignmentDate = @dtNow 

FROM PendingPersCoverage50 PC50 
 INNER JOIN PersonsCampus P50 
 ON P50.[mapJobsID] = PC50.[mapJobsID] AND 
    P50.[mapEmployersID] = PC50.[mapEmployersID] AND 
    P50.[PersonsID] = PC50.[PersonsID] 
 INNER JOIN DataInCVSLOA DI 
 ON P50.[SSN] = DI.[SSN] AND 
	DI.[ErrorFlag] IS NULL 
WHERE PC50.[ChangeFlag] = 'U'
 
 
 IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

--	/*************************************************************************
--	 Update Class
--	*************************************************************************/
--	SET @varLogMsg = 'Update Class' 
--	 
--	UPDATE Persons50
--	SET P50.eeClassID = --some class id
--		P50.ClassDate = GETDATE()
--		P50.ChangeFlag = 'U'	
--	FROM Persons50 P50 
--	 INNER JOIN DataInCVSLOA DI 
--	 ON P50.[SSN] = DI.[SSN] AND 
--		DI.[ErrorFlag] IS NULL 
--	WHERE P50.[mapJobsID] = @intJobsID 
--	 AND P50.[mapEmployersID] = @intEmployersID 
--	 AND (DI.[BasCovEndDt] IS NOT NULL
--		OR DI.[BasADDCovEndDt] IS NOT NULL) 
--	 
--	 IF @@ERROR != 0 
--	 BEGIN 
--	  SET  @intError = 1 
--	  GOTO  ERRORHANDLER 
--	 END 
--	 
--	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

RETURN 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 SELECT @varMessage = 
  CASE @intError 
   WHEN 1 THEN 'Error There was a Problem Updating Persons Data on LOA' 
 
  END 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go
