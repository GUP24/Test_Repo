CREATE PROCEDURE stage.sp_EditCheck_IDI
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

Authors	:	Gopala					10/08/2007		TD #2836 (BAEDI)

History:	
				
			
Notes:		

Sample:

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 111
	SET 	@intJobsID 			= 1176

EXEC [sp_EditCheck_IDI]	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 111		
	SET 	@intJobsID 			= 1176	
*/

SET @varStoredProc = 'sp_EditCheck_IDI'

/*************************************************************************
	BAFF Employee Coverage Record Edit checks
	
	Rule checks 
*************************************************************************/
SET @vcTableName = 'BAFFInEmployeeCoverage'



/*************************************************************************
	Edit Checks on Life70 fields
*************************************************************************/

SET @varLogMsg = 'BAFFEC - IDI EC'

SET @vcTableName = 'DataInIDIDeduction'

EXEC sp_EditCheck_Rules 					@intEmployersID, @intJobsID, @intLogLoadID, @vcTableName


EXEC sp_ec_IDI_Invalid_EffectiveDate			@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_GLTC_Invalid_EffectiveDate', 1


/*
EXEC sp_ec_VWB_Life70_Invalid_ProductTypePlanCode	@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_ProductTypePlanCode', 1


*/
EXEC sp_ec_IDI_Coverage_Without_Employee 	@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_GLTC_Coverage_Without_Employee', 1


EXEC sp_ec_IDI_Invalid_TransactionType		@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_GLTC_Invalid_TransactionType', 1

/*
EXEC sp_ec_VWB_Life70_Invalid_DeductionAmount		@intJobsID, @vcTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_VWB_Life70_Invalid_DeductionAmount', 1
*/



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
