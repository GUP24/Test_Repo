create procedure stage.sp_dp_pb_Interface_Inbound_Generic
								(
								@intEmployersID 	AS int, 
								@intJobsID 			AS int,
								@intLogLoadID 		AS int,
								@intTestMode 		AS int,
								@intAuditMode 		AS int,
								@intTrackChanges 	AS int,
								@intNextYearMode 	AS int,
								@intJobType   		AS int
								)


AS


/******************************************************************
Purpose :	This Proc will do a standard Data extraction from Campus to Mapper for all Inbound Jobs

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
			NextYearMode
		
Returns :   None

Authors	:	Richard W Collins		02/07/2009

History:	
			
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intLogLoadID 			int
	DECLARE @intTestMode 			int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE	@intNextYearMode  		int
	DECLARE @intJobType 			int
	
	

	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intLogLoadID 		= -1
	SET 	@intTestMode 		= 1
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intNextYearMode 	= 0	
	SET 	@intJobType 		= 50

EXEC sp_dp_pb_Interface_Inbound_Generic	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)

DECLARE	@vcRegValue		varchar(255)
/*

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	DECLARE @intJobType 			int
	

	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
	SET		@intJobType			= xx
	
	
*/

SET NOCOUNT ON

SET @varInterfaceSPName = 'sp_dp_pb_Interface_Inbound_Generic'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'StepCount to Zero', 0, 0




/***

	Save Initial Data from Inbound into ArchiveDataInpbGeneric
	
***/

SET  @varLog = 'Archive Data in Generic Table'


DELETE FROM ArchiveDataInpbGeneric

INSERT INTO ArchiveDataInpbGeneric
SELECT * FROM DataInpbGeneric

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 



/*************************************************************************
	Execute Job Specific Logic
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges
	This should include all of the following:
	1. Conversions
	2. Edit Checks (standard + any special)
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + 
					CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)
					
SET  @varLog = 'Parameter list for sp_JobLogic :' + @varParamList
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 						

EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_JobLogic',  	
								@varParamList,
								@intError OUTPUT

IF(@intError > 0)
	BEGIN
		SET	@intError = 4
		GOTO ERRORHANDLER
	END
	
IF(@intError = -1)
	BEGIN
		SET @varMessage = 'DEBUG HALT prior to execution of JobLogic'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varMessage, 0, 0
		RAISERROR(@varMessage, 16, 1)
		RETURN
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed Job Logic Stored Procedure'	
	


/*************************************************************************
	UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	
	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 14
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'UpdateLoadLogID'	
	
/*************************************************************************
	Update FileName for mapFileCreator and mapErrorReport if
	the StaticFileName and StaticErrorFileName keys are present
*************************************************************************/	
EXEC sp_br_UpdateJobFileName @intEmployersID, @intJobsID
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 15
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Update FileName'	

/*************************************************************************
	Conclude Job Logging to mapDataProcessorMonitor
*************************************************************************/
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Step Count END', 0, 0


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error Deleting the Error Table'
			WHEN 2 THEN 'Error getting xxxCampus tables to xxx50 Tables'
			WHEN 4 THEN 'Error calling the stored procedure called from Job Registry Key sp_JobLogic'
			WHEN 5 THEN 'Error Populating Mapper Table Persons'
			WHEN 6 THEN 'Error Populating Mapper Table PersonCoverage'
			WHEN 7 THEN 'Error Populating Mapper Table PendingPersonCoverage'
			WHEN 8 THEN 'Error Populating Mapper Table Dependents'
			WHEN 9 THEN 'Error Populating Mapper Table DependentCoverage'
			WHEN 10 THEN 'Error Populating Mapper Table BeneficiaryPercentage'
			WHEN 11 THEN 'Error Populating Mapper Table PremiumPayment'
			WHEN 12 THEN 'Error Populating Mapper Table EOI'
			WHEN 13 THEN 'Error during sp_Update_Mapper'
			WHEN 14 THEN 'Problem Updating the FileLoadLogID'
			WHEN 15 THEN 'Problem Updating the FileName'
			WHEN 16 THEN 'Problem Cleaning MapLogChanges Table'
			WHEN 16 THEN 'Problem on Track changes'
			WHEN 18 THEN 'Problem on Dependents Change Flag'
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
