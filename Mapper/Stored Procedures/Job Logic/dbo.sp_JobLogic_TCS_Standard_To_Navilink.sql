CREATE PROCEDURE [STAGE].[sp_JobLogic_TCS_Standard_To_Navilink]
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job Standard Navilink TCS Output job logic 

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		04/03/2009	TD#3421 (BAEDI) and ITG #102768

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 131
SET		@intJobsID 			= 1303
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_TCS_Standard_To_Navilink]	@intEmployersID, 
														@intJobsID,
														@intLogLoadID,
														@intTestMode,
														@intAuditMode,
														@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)


DECLARE @intAddBackTerm		int
DECLARE @intAddBackChange	int
DECLARE	@vcRegValue			varchar(255)

DECLARE @varCustomerNumber AS varchar(255)
DECLARE @varCustomerName AS varchar(255)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 131
	SET		@intJobsID 			= 1303
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_TCS_Standard_To_Navilink'

SET @intAddBackTerm = 0
SET @intAddBackChange = 0




-- Retrieve TCS Data for Customer

SET @varStoredProc = 'Retrieve TCS Data for Customer'

EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT	
EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_CustomerName',@varCustomerName OUTPUT	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	Apply TCS Customer Number to all tables
*************************************************************************/
SET @varLogMsg = 'Apply TCS Customer Number to all tables'

UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSDemo 		DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSCoverage 	DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSDeduction 	DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSFMLA1 		DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSFMLA2 		DO WHERE DO.mapJobsID = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
/*************************************************************************
	Execute TCS Job Specific Logic
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode
	
	Execute this stored procedure once per Code Section
*************************************************************************/
SET @varParamList = ' '	+ CAST(@intEmployersID as varchar) + ', ' 
						+ CAST(@intJobsID as varchar) + ', ' 
						+ CAST(@intLogLoadID as varchar) + ', ' 
						+ CAST(@intTestMode as varchar) + ', ' 
						+ CAST(@intAuditMode as varchar) + ', ' 
						+ CAST(@intTrackChanges as varchar)
					
SET  @varLog = 'Parameter list for sp_TCS_JobLogic :' + @varParamList
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName,@varLog 				


EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_TCS_JobLogic',  	
								@varParamList,
								@intError OUTPUT

IF(@intError > 1)  -- 1 is the error for job logic SP not specified
	BEGIN
		SET	@intError = 8
		GOTO ERRORHANDLER
	END

IF(@intError = -1)
	BEGIN
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0
		RAISERROR('DEBUG HALT prior to execution of ESO JobLogic', 16, 1)
		RETURN
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions for TCS Table - PreTrackChanges '

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/*************************************************************************
BUSINESS RULES - TCS Formatting
*************************************************************************/
SET @varLogMsg = 'Business Rules - TCS Master Formatting Complete - PreTrackChanges'

EXEC sp_br_TCS_MasterFormatting 	@intEmployersID, @intJobsID, @intLogLoadID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
	

		/*************************************************************************
			Get Job Registry Key Value for Track Change Options
		*************************************************************************/
	
		-- Add Back Terms
		EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_TC_AddBackTerm',@vcRegValue OUTPUT	
									
											
		IF(ISNULL(@vcRegValue,'') != '')
		BEGIN
			
			SET @varLogMsg = 'TCS_TC_AddBackTerm = ' + @vcRegValue
		
			SET @intAddBackTerm = CAST(@vcRegValue as int)
			
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		END
		

		EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_TC_AddBackChange',@vcRegValue OUTPUT	
									
		-- Add Back Change
		IF(ISNULL(@vcRegValue,'') != '')
		BEGIN
			
			SET @varLogMsg = 'TCS_TC_AddBackChange = ' + @vcRegValue
		
			SET @intAddBackChange = CAST(@vcRegValue as int)
			
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		END
		
		
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											' AND A.[ProductBAFFCode] = B.[ProductBAFFCode] ',
											@intAddBackTerm,
											@intAddBackChange,
											'PersonsID'



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/*************************************************************************
			Execute ESO Track Changes Specific Logic
			Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode

			Execute this stored procedure once per Code Section
		*************************************************************************/
		SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' 
								+ CAST(@intJobsID as varchar) + ', ' 
								+ CAST(@intLogLoadID as varchar) + ', ' 
								+ CAST(@intTestMode as varchar) + ', ' 
								+ CAST(@intAuditMode as varchar) + ', ' 
								+ CAST(@intTrackChanges as varchar)

		SET  @varLog = 'Parameter list for sp_TCS_TrackChanges_Logic :' + @varParamList
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLog 				


		EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
										@intJobsID, 
										'sp_TCS_TrackChanges_Logic',  	
										@varParamList,
										@intError OUTPUT

		IF(@intError > 1)  -- 1 is the error for job logic SP not specified
			BEGIN
				SET	@intError = 8
				GOTO ERRORHANDLER
			END

		IF(@intError = -1)
			BEGIN
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'DEBUG HALT prior to execution of JobLogic', 0, 0
				RAISERROR('DEBUG HALT prior to execution of ESO Track Changes Logic', 16, 1)
				RETURN
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'

	

	END

	
/*************************************************************************
	Format Terms Added Back
*************************************************************************/
	
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutTCSDemo'		, 'EmploymentTerminationDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutTCSCoverage'	, 'CoverageTerminationDate',	101	

/*************************************************************************
	HEADER RECORD 
*************************************************************************/


SET @varLogMsg = 'Insert Header record'

INSERT INTO DataOutTCSHeader
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	ProcessDateTime,
	CustomerNumber,
	CustomerName,
	EnrollmentType
)
SELECT
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	'01',
	convert(varchar,GETDATE(),120),
	@varCustomerNumber,
	@varCustomerName,
	'1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
	
/*************************************************************************
	Format Process Date
*************************************************************************/
SET @varLogMsg = 'Format Process Date'

UPDATE	DO
SET		ProcessDateTime = LEFT(ProcessDateTime,10) + '-' + SUBSTRING(ProcessDateTime,12,2) + '.' + SUBSTRING(ProcessDateTime,15,2) + '.' + SUBSTRING(ProcessDateTime,18,2) + '.000000'
FROM	DataOutTCSHeader DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
	
/*************************************************************************
	TRAILER RECORD 
*************************************************************************/

DECLARE @intDemoCount AS INT
DECLARE @intCoverageCount AS INT
DECLARE @intDeductionCount AS INT
DECLARE @intFMLA1Count AS INT
DECLARE @intFMLA2Count AS INT

SET @varLogMsg = 'Retrieve Counts for Trailer Record'

SELECT @intDemoCount = COUNT(*) FROM DataOutTCSDemo WHERE mapJobsID = @intJobsID AND ErrorFlag IS NULL
SELECT @intCoverageCount = COUNT(*) FROM DataOutTCSCoverage WHERE mapJobsID = @intJobsID AND ErrorFlag IS NULL
SELECT @intDeductionCount = COUNT(*) FROM DataOutTCSDeduction WHERE mapJobsID = @intJobsID AND ErrorFlag IS NULL
SELECT @intFMLA1Count = COUNT(*) FROM DataOutTCSFMLA1 WHERE mapJobsID = @intJobsID AND ErrorFlag IS NULL
SELECT @intFMLA2Count = COUNT(*) FROM DataOutTCSFMLA2 WHERE mapJobsID = @intJobsID AND ErrorFlag IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*
SET @varStoredProc = 'Clear Trailer record'

DELETE FROM DataOutTCSTrailer
WHERE mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
*/

SET @varLogMsg = 'Insert Trailer record'

INSERT INTO DataOutTCSTrailer
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	CustomerNumber,
	TotalIndividualBasicDataRecords,
	TotalCoverageRecords,
	TotalPaymentDeductionRecords,
	TotalFMLA1DataRecords,
	TotalFMLA2DataRecords
	
)
SELECT
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	'99',
	@varCustomerNumber,
	@intDemoCount,
	@intCoverageCount,
	@intDeductionCount,
	@intFMLA1Count,
	@intFMLA2Count
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
		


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN