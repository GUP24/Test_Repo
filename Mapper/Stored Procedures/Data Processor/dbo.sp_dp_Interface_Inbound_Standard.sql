create procedure stage.sp_dp_Interface_Inbound_Standard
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

Authors	:	Richard W Collins		04/06/2006

History:	Richard W Collins		04/06/2006	
			Created per TD #922 to be called from DP.NET
			- Added parameters now passed in from DP.NET
			- Removed Link Server, Job Prefs, LoadLogID, camTables and xxxCampus Table stored procedure calls
			
			Richard W Collins		06/12/2006	TD #922 (BAEDI)
			- Added feature to set sp_JobLogic = -1 to halt execution for debugging
			  (raise error)
			
			Richard W Collins		08/20/2007	TD #2467 (BAEDI)
			- Added new coding to mark DataInBAFFEmployees, ArchiveDataInBAFFEmployees, ArchiveDataInBAFFEmployeesHistory
			with errored records for track changes purposes. -- CANCELLED
			
			Richard W Collins		09/19/2007	TD #2518 (BAEDI)
			- Error out records with invalid dates (outside of range for smalldatetime)
			
			Richard W Collins		04/30/2008	TD #2894 (BAEDI)
			- Added Dependent change analysis to Job Type #55
			
			Gopala					10/01/2008	TD #2999 (BAEDI)
			- Added SP sp_br_Add_Back_Demographic_Employees_BAFF to add back EM records if only DE has changed. This is 
			  done because we need EM and DE for edit checks for DE records.
			
			Richard W Collins		01/30/2009	TD #3381 (BAEDI)
			- Added Registry Key to skip Population & MapperUpdate stored procedure calls
			
			
			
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

EXEC sp_dp_Interface_Inbound_Standard	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode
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

SET @varInterfaceSPName = 'sp_dp_Interface_Inbound_Standard'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'StepCount to Zero', 0, 0

/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Clear mapErrors Table'


/*************************************************************************
		TD #2518
		Error Out data which has invalid date/time values (outside range of smalldatetime)
*************************************************************************/

EXEC sp_ec_dp_InvalidDateTime @intJobsID, @intJobType


/*************************************************************************
		BAFF ONLY - Process only changed data since last time
*************************************************************************/
IF(@intTrackChanges > 0 AND @intJobType = 55)
	BEGIN
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Start Change Analysis'
		
		EXEC [dbo].[sp_br_Detect_Demographic_Change_Info_BAFF]
			@intEmployersID 			=	@intEmployersID, 
			@intJobsID 					=	@intJobsID,
			@intFileLoadLogID			=	@intLogLoadID,
			@intTestMode				=	@intTestMode,
			@vcSourceInTableName		=	'BAFFInEmployees',
			@vcTableName				=	'DataInBAFFEmployees',
			@vcArchiveTableName			=	'ArchiveDataInBAFFEmployees',
			@vcArchiveHistoryTableName	=	'ArchiveDataInBAFFEmployeesHistory'


		-- TD #2894 (Dependent Change Analysis)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Change Analysis - Dependents'

		EXEC [dbo].[sp_br_Detect_Demographic_Change_Info_BAFF]
			@intEmployersID 			=	@intEmployersID, 
			@intJobsID 					=	@intJobsID,
			@intFileLoadLogID			=	@intLogLoadID,
			@intTestMode				=	@intTestMode,
			@vcSourceInTableName		=	'BAFFInDependents',
			@vcTableName				=	'DataInBAFFDependents',
			@vcArchiveTableName			=	'ArchiveDataInBAFFDependents',
			@vcArchiveHistoryTableName	=	'ArchiveDataInBAFFDependentsHistory',
			@vcMapperID					=	'ExternalKey'
			
		/*****************************			
		Add logic to add back EM if only DE records have changed. TD #2894
		*****************************/
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Change Analysis - Add back EM'

		EXEC [dbo].[sp_br_Add_Back_Demographic_Employees_BAFF]
			@intEmployersID 			=	@intEmployersID, 
			@intJobsID 					=	@intJobsID,
			@intFileLoadLogID			=	@intLogLoadID,
			@intTestMode				=	@intTestMode
		
	END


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
	POPULATE MAPPER TABLES
*************************************************************************/

/*************************************************************************
	Default Product partial track changes logic
*************************************************************************/

EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'DP_Inboud_SkipPopulateAndUpdate',
							@vcRegValue OUTPUT


IF(ISNULL(@vcRegValue,'') = '1')
BEGIN
	
	GOTO SkipPopulateUpdate

END


/*************************************************************************
	Persons
*************************************************************************/
EXEC sp_populate_Persons 					@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END



EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: Persons'	



/*************************************************************************
	PersonCoverage
*************************************************************************/

EXEC sp_populate_PersonCoverage				@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: PersonCoverage'	


/*************************************************************************
	PendingPersonCoverage
*************************************************************************/

EXEC sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: PendingPersonCoverage'	


/*************************************************************************
	Dependents
*************************************************************************/

EXEC sp_populate_Dependents 				@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: Dependents'	


/*************************************************************************
	DependentCoverage
*************************************************************************/

EXEC sp_populate_DependentCoverage 			@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: DependentCoverage'	

/*************************************************************************
	BeneficiaryPercentage
*************************************************************************/

EXEC sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: BeneficiaryPercentage'	


/*************************************************************************
	PremiumPayment
*************************************************************************/

EXEC sp_populate_PremiumPayment				@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: PremiumPayment'	


/*************************************************************************
	EOI
*************************************************************************/

EXEC sp_populate_EOI						@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Populate Mapper Table: EOI'	


/*************************************************************************
	Call customized code for inbound job
*************************************************************************/

EXEC sp_update_MapperData					@intEmployersID, @intJobsID
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'sp_update_MapperData'	


SkipPopulateUpdate:
/*************************************************************************
	Update Dependents Change Flag for Sync'ing to Campus TD #2894
*************************************************************************/
EXEC sp_br_UpdateDependentsChangeFlag			@intEmployersID, @intJobsID
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 18
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'sp_update_MapperData'	



/*************************************************************************
		TD 2467 -- Mark DataInBAFFEmployees for inbound change analysis
		when EE errors out, mark ActionFlag as Error in the History
		-- TD Closed by Andrew Perkins prior to the inclusion of this logic
*************************************************************************/
/*
IF(@intTrackChanges > 0 AND @intJobType = 55)
BEGIN

	UPDATE	DI
	SET		ErrorFlag = BI.[ErrorFlag]
	FROM	DataInBAFFEmployees DI
			INNER JOIN BAFFInEmployees BI 
				ON	DI.[mapJobsID] 			= 	BI.[mapJobsID]
				AND	DI.[mapFileLoadLogID] 	= 	@intLogLoadID
				AND	DI.[SSN] 				= 	BI.[SSN]
	WHERE	DI.[mapJobsID] = @intJobsID
	
	UPDATE	DI
	SET		ErrorFlag = BI.[ErrorFlag]
	FROM	ArchiveDataInBAFFEmployees DI
				INNER JOIN BAFFInEmployees BI 
					ON	DI.[mapJobsID] 			= 	BI.[mapJobsID]
					AND	DI.[mapFileLoadLogID] 	= 	@intLogLoadID
					AND	DI.[SSN] 				= 	BI.[SSN]
	WHERE	DI.[mapJobsID] = @intJobsID

	UPDATE	DI
	SET		ErrorFlag = BI.[ErrorFlag]
	FROM	ArchiveDataInBAFFEmployeesHistory DI
				INNER JOIN BAFFInEmployees BI 
					ON	DI.[mapJobsID] 			= 	BI.[mapJobsID]
					AND	DI.[mapFileLoadLogID] 	= 	@intLogLoadID
					AND	DI.[SSN] 				= 	BI.[SSN]
	WHERE	DI.[mapJobsID] = @intJobsID
END
*/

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
CLEAN UP MAPLOGCHANGES TABLE
*************************************************************************/
EXEC sp_del_mapLogChanges	@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 16
		GOTO ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Clean up MapLogChanges Table'	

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
