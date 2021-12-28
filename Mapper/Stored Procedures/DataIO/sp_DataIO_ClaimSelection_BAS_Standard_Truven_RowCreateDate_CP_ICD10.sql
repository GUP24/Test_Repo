create PROCEDURE [STAGE].[sp_DataIO_ClaimSelection_BAS_Standard_Truven_RowCreateDate_CP_ICD10]
(
       @intClientID    as int,                                                                                                         
       @intJobID      as int,                                                                                                      
       @intSystemID  as int,                                                                                                      
       @intJobRunLogID  as int,                                                                                                      
       @intTestMode    as int,                                                                                                        
       @intAuditMode    as int,                                                                                                        
       @intTrackChanges as int   

)


AS


/******************************************************************
Purpose :	This Proc will populate the DataIO table(s) for Standard
		Truven Claims & Payments feeds with updated ICD10 codes
		It uses RowCreateDate instead of DisabilityBeginDate.

Table(s):	basJobClaimSelection
   			
Inputs  :   mapClientID
			mapJobID
            mapJobRunDate

Returns :   None

Authors :   QC #204608
            Larry Huse					12/1/2015
	    
History:    

Notes:

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)
DECLARE @intPayFrequency		int
DECLARE @dtPayStart			datetime
DECLARE @dtPayEnd			datetime
DECLARE @runDate			datetime

/******************************************************************
  Get JobRunLogID
*******************************************************************/


SET @varSPName = object_name(@@procid)

EXEC	sp_mapGetDBRegValue     @intClientID,
				@intJobID,
				'CurrentJobRunLogID',
				@vcRegValue OUTPUT
							
SET	@intJobRunLogID	= @vcRegValue
SET	@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'JobRunDate',
							@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @runDate = GetDate()
END
ELSE
BEGIN
	SET @runDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*


*/


DELETE
FROM basJobClaimSelection
WHERE mapJobID = @intJobID

/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

INSERT INTO basJobClaimSelection
( 
  mapClientID,
  mapJobID,
  mapFileLoadLogID,
  ClaimID, 
  ClaimantCustomerID,
  ClaimPaymentID
)
SELECT DISTINCT @intClientID, @intJobID, @intJobRunLogID, IA.ClaimID, IA.ClaimantCustomerID, CP.ClaimPaymentID 
FROM basIndividualAgreement IA
	INNER JOIN basClaim C
		ON IA.ClaimID = C.ClaimID
		AND IA.mapJobID = C.mapJobID
	INNER JOIN basClaimantInfo CLI
		ON IA.ClaimID = CLI.ClaimID
		AND IA.mapJobID = CLI.mapJobID
	INNER JOIN basClaimStatus CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
	INNER JOIN mapJobBASPolicy P
		ON IA.PolicyID = P.basPolicyID
		AND IA.mapJobID = P.mapJobID
	LEFT JOIN basClaimPayment CP
		ON IA.ClaimID = CP.ClaimID
		AND IA.mapJobID = CP.mapJobID		
		AND CP.ClaimPaymentRecordCreateTimestamp >= ISNULL(P.cpHistoricalDate, '1900-01-01')
WHERE IA.mapJobID = @intJobID
	AND C.RowCreateDate >= ISNULL(P.cpHistoricalDate, '1900-01-01')
	AND M.OCIStatusReason NOT IN ('Marked Up In Error')
	AND C.AdminAreaCode NOT IN ('LIF')
	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

	
RETURN

ERRORHANDLER:
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage =
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
