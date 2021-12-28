CREATE PROCEDURE stage.sp_EditCheck_VWB_Life70
	(	
			@intEmployersID	AS int,
			@intJobsID 		AS int,
			@intLogLoadID	AS int
	)

AS



/******************************************************************
Purpose :	This Proc will perform standard Inbound Interface logic for BAFF Demo files to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins		05/26/2006		TD #1365 (BAEDI) and ITG #37427

History:	Richard W Collins		11/20/2006		TD #1885 (BAEDI) and ITG #44941
			Commented out Edit Check for sp_ec_VWB_Life70_Invalid_Change_Deduction
			
			Richard W Collins		11/21/2006		TD #1901 (BAEDI) and ITG #44941
			Added edit check for Stop Transaction with a non-zero Deduction Amount
			
			Richard W Collins		02/21/2006		TD #2165 (BAEDI) and ITG #48162
			Added edit check to fail EE with an invalid deduction amount as configured in
			the carVWBConfiguredDeductions table.
				
			
Notes:		

Sample:

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx

EXEC [sp_EditCheck_VWB_Life70]	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)

DECLARE @intRecordCount 		int
DECLARE @intTotalRecords 		int

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
DECLARE @varRegKeyValue			varchar(255)

/*
DECLARE	@dtStartDate			datetime
DECLARE	@varSPName				varchar(100)
DECLARE	@varProcessBlock		varchar(255)

SELECT @varSPName = OBJECT_NAME(@@PROCID)


*/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= xx		
	SET 	@intJobsID 			= xxx	
*/

SET @varStoredProc = 'sp_EditCheck_VWB_Life70'

/*************************************************************************
	BAFF Employee Coverage Record Edit checks
	
	Rule checks 
*************************************************************************/
SET @vcTableName = 'BAFFInEmployeeCoverage'



/*************************************************************************
	Edit Checks on Life70 fields
*************************************************************************/

SET @varLogMsg = 'BAFFEC - VWB Life70 EC'

SET @vcTableName = 'DataInVWBLife70'

EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName



/*************************************************************************
	BAFF Employee Coverage Record Edit checks
	
	Customized BAFF checks on EC Records for VWB Life70
*************************************************************************/

/*

TD #1885

EXEC sp_ec_VWB_Life70_Invalid_Change_Deduction 			@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_Change_Deduction', 1
*/

/*	
EXEC sp_ec_VWB_Life70_Invalid_Stop_Deduction 			@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_Stop_Deduction', 1


*/	

EXEC sp_ec_VWB_Life70_Invalid_EffectiveDate			@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_EffectiveDate', 1



EXEC sp_ec_VWB_Life70_Invalid_ProductTypePlanCode	@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_ProductTypePlanCode', 1



EXEC sp_ec_VWB_Life70_Coverage_Without_Employee 	@intJobsID, @vcTableName

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Coverage_Without_Employee', 1


EXEC sp_ec_VWB_Life70_Invalid_TransactionType		@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_TransactionType', 1


EXEC sp_ec_VWB_Life70_Invalid_DeductionAmount		@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_DeductionAmount', 1


/**************************************************************************
	TD #1901
	
	New Edit check to error Stop Transaction with a non-zero Deduction Amount.

***************************************************************************/

EXEC sp_ec_VWB_Life70_Invalid_Stop_Deduction_With_NonZeroAmount		@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_Stop_Deduction_With_NonZeroAmount', 1


/*************************************************************************
	Check registry key VWB_Life70_Error_EE_WithoutListedStatus and if present
	error Life70 coverage record without an EE with the listed Persons status
*************************************************************************/

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'VWB_Life70_Error_EE_WithoutListedStatus', @varRegKeyValue OUTPUT

IF ISNULL(@varRegKeyValue,'') != '' 
	BEGIN
	
		EXEC sp_ec_VWB_Life70_Coverage_Without_Active_Employee 	@intJobsID, @vcTableName, @varRegKeyValue
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Coverage_Without_Active_Employee', 1


	END


/*************************************************************************
	Check registry key VWB_DW_Error_EE_DeductionNotConfigured and if present
	error Life70 coverage record without an EE with the listed Persons status
*************************************************************************/

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'VWB_DW_Error_EE_DeductionNotConfigured', @varRegKeyValue OUTPUT

IF ISNULL(@varRegKeyValue,'') != '' 
	BEGIN
	
		EXEC sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured 	@intJobsID, @vcTableName
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured', 1


	END






RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
