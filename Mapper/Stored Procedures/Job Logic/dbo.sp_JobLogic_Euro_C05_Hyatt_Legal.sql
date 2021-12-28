CREATE PROCEDURE stage.sp_JobLogic_Euro_C05_Hyatt_Legal
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		06/27/2006

History:	
			Thuy Bui				02/23/2004		Added code for Trailer table
												
			Richard W Collins		03/01/2005		Added hyphens to SSN per ISD 2005.02
													Rewrote Trailer to match 2005.02 ISD
													
													
			Richard W Collins		03/22/2005		Added code to update the mapFileCreator Filename

			Thuy Bui				12/15/2005		TD #756, Version 2006.01, Trailer information
			
			Richard W Collins		02/09/2007		TD #2122 (BAEDI) and ITG #48162

				Connie's logic:

					[Please do not send any termination dates earlier than the plan year. I will update the ISD.]

				has been removed per this TD.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 423
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C05_Hyatt_Legal]	@intEmployersID, 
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
DECLARE	@varTableName			varchar(255)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 423
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C05_Hyatt_Legal'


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
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

SET	@varTableName = 'DataOutEuroC05HyattLegal'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EmployeeEffectiveDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate', 			112


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'TerminationDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '30',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 112


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		EXEC [dbo].[sp_br_DoNotSendTerm] 	@intJobsID		= 	@intJobsID,
											@vcTableName	=	'DataOutEuroC05HyattLegal',
											@vcColumnName	=	'TerminationDate',
											@intTimeOrDays	= 	60
		

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
			
		/**********************************************************************************************	
				Do not send term updated terms which are older than 60 days
		**********************************************************************************************/			
		UPDATE	DO
		SET		[ErrorFlag] = 3
		FROM	DataOutEuroC05HyattLegal AS DO
				INNER JOIN ArchiveDataOutEuroC05HyattLegal ADO
					ON 		ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DATEDIFF(d,CAST(DO.[TerminationDate] AS datetime),getdate()) > 60
		
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/**********************************************************************************************	
		Connie Chang <cchang>, 4/22/2004: 
		Please do not send any termination dates earlier than the plan year. I will update the ISD.
		
		TD #2122 - LOGIC REMOVED PER TD
**********************************************************************************************/
/*
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutEuroC05HyattLegal AS DO
		INNER JOIN camProducts AS PROD	ON	PROD.[ProductsID] = DO.[CampusProductsID]
										AND	CAST(DO.[TerminationDate] AS datetime) < CAST(PROD.[ProductPlanStartDate] AS datetime)
WHERE	[mapJobsID] = @intJobsID
*/




/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/


/**********************
*****	Trailer  ******
**********************/
DECLARE @intCountParticipant				int
DECLARE @intCountERWWNYParticipant			int
DECLARE @intCountERWWSFParticipant			int
DECLARE @intCountERWWHQParticipant			int
DECLARE @intCountERWW4DASLParticipant		int
DECLARE @intCountERWW4DDevonParticipant		int
DECLARE @intCountERWW4DBostonParticipant	int
DECLARE @intCountERWW4DCorporateParticipant	int
DECLARE @intCountERWW4DNYParticipant		int
DECLARE @intCountERWW4DWiltonParticipant	int
DECLARE @intCountERWW4DBRANNParticipant		int
DECLARE @intCountERWW4DMagnetParticipant	int
DECLARE @intCountERWW4DHavasParticipant		int


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
	

--Get Counts of the Records
SELECT 	@intCountERWWNYParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW - New York, NY'
	

--Get Counts of the Records
SELECT 	@intCountERWWSFParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW - San Francisco'
	

--Get Counts of the Records
SELECT 	@intCountERWWHQParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW (HQ)'
	

--Get Counts of the Records
SELECT 	@intCountERWW4DASLParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - ASL'
	

--Get Counts of the Records
SELECT 	@intCountERWW4DDevonParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Devon'
	

--Get Counts of the Records
SELECT 	@intCountERWW4DBostonParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Boston (Circle)'
	
--Get Counts of the Records
SELECT 	@intCountERWW4DCorporateParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Corporate (Circle)'

--Get Counts of the Records
SELECT 	@intCountERWW4DNYParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - New York (Circle)'

--Get Counts of the Records
SELECT 	@intCountERWW4DWiltonParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Wilton (Circle)'

--Get Counts of the Records
SELECT 	@intCountERWW4DBRANNParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - BRANN'

--Get Counts of the Records
SELECT 	@intCountERWW4DMagnetParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW Magnet'

--Get Counts of the Records
SELECT 	@intCountERWW4DHavasParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'Havas'

--Purge the data for the load
DELETE
FROM	DataOutEuroC05HyattLegalTrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC05HyattLegalTrailer --
************************************************************/
INSERT	INTO DataOutEuroC05HyattLegalTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		-- [PersonsID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[TotalParticipants],
		[TotalParticipantsCount],
		[TotalERWWNYParticipants],
		[TotalERWWNYParticipantsCount],
		[TotalERWWSFParticipants],
		[TotalERWWSFParticipantsCount],
		[TotalERWWHQParticipants],
		[TotalERWWHQParticipantsCount],
		[TotalERWW4DASLParticipants],
		[TotalERWW4DASLParticipantsCount],
		[TotalERWW4DDevonParticipants],
		[TotalERWW4DDevonParticipantsCount],
		[TotalERWW4DBostonParticipants],
		[TotalERWW4DBostonParticipantsCount],
		[TotalERWW4DCorporateParticipants],
		[TotalERWW4DCorporateParticipantsCount],
		[TotalERWW4DNYParticipants],
		[TotalERWW4DNYParticipantsCount],
		[TotalERWW4DWiltonParticipants],
		[TotalERWW4DWiltonParticipantsCount],
		[TotalERWW4DBRANNParticipants],
		[TotalERWW4DBRANNParticipantsCount],
		[TotalERWWMagnetParticipants],
		[TotalERWWMagnetParticipantsCount],
		[TotalERWWHavasParticipants],
		[TotalERWWHavasParticipantsCount],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		-- [IncludeInFile],
		-- [ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				-- P.[PersonsID],                                                    -- [PersonsID]
				-- P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				-- P.[IsSubscriber],                                                 -- [IsSubscriber]
				-- P.[PersonsMapperID],                                              -- [PersonsMapperID]
				-- P.[DependentsMapperID],                                           -- [DependentsMapperID]
				-- P.[MapperID],                                                     -- [MapperID]
				'Total Participants',                                            -- [TotalParticipants]
				@intCountParticipant,                                       -- [TotalParticipantsCount]
				'Total ERWW-NY',                                         -- [TotalERWWNYParticipants]
				@intCountERWWNYParticipant,                                    -- [TotalERWWNYParticipantsCount]
				'Total ERWW-SF',                                  -- [TotalERWWSFParticipants]
				@intCountERWWSFParticipant,                             -- [TotalERWWSFParticipantsCount]
				'Total ERWW (HQ)',                                    -- [TotalERWWHQParticipants]
				@intCountERWWHQParticipant,                               -- [TotalERWWHQParticipantsCount]
				'Total ERWW 4D - ASL',                                      -- [TotalERWW4DASLParticipants]
				@intCountERWW4DASLParticipant,                                 -- [TotalERWW4DASLParticipantsCount]
				'Total ERWW 4D - Devon',                                       -- [TotalERWW4DDevonParticipants]
				@intCountERWW4DDevonParticipant,                                  -- [TotalERWW4DDevonParticipantsCount]
				'Total ERWW 4D - Boston (Circle)',                                       -- [TotalERWW4DBostonParticipants]
				@intCountERWW4DBostonParticipant,                                  -- [TotalERWW4DBostonParticipantsCount]
				'Total ERWW 4D - Corporate (Circle)',                                       -- [TotalERWW4DCorporateParticipants]
				@intCountERWW4DCorporateParticipant,                                  -- [TotalERWW4DCorporateParticipantsCount]
				'Total ERWW 4D - New York (Circle)',                                       -- [TotalERWW4DNYParticipants]
				@intCountERWW4DNYParticipant,                                  -- [TotalERWW4DNYParticipantsCount]
				'Total ERWW 4D - Wilton (Circle)',                                       -- [TotalERWW4DWiltonParticipants]
				@intCountERWW4DWiltonParticipant,                                  -- [TotalERWW4DWiltonParticipantsCount]
				'Total ERWW 4D - BRANN',                                       -- [TotalERWW4DBRANNParticipants]
				@intCountERWW4DBRANNParticipant,                                  -- [TotalERWW4DBRANNParticipantsCount]
				'Total ERWW 4D - Magnet',                                       -- [TotalERWWMagnetParticipants]
				@intCountERWW4DMagnetParticipant,                                  -- [TotalERWWMagnetParticipantsCount]
				'Total ERWW 4D - Havas',                                       -- [TotalERWWHavasParticipants]
				@intCountERWW4DHavasParticipant,                                  -- [TotalERWWHavasParticipantsCount]
				
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				-- P.[IncludeInFile],                                                -- [IncludeInFile]
				-- P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


--Purge the data for the load
DELETE
FROM	DataOutEuroC05HyattLegalTrailer3
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutEuroC05HyattLegalTrailer3 --
************************************************************/
INSERT	INTO DataOutEuroC05HyattLegalTrailer3
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[FieldName],
		[FieldValue],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'Total Participants',                                                    -- [FieldName]
				(
					SELECT 	COUNT(*)
					FROM 	DataOutEuroC05HyattLegal
					WHERE 	[mapJobsID] = @intJobsID
					AND 	[ErrorFlag] IS NULL
					AND 	[ActionFlag] IS NOT NULL
				),                                                   -- [FieldValue]
				NULL,                                                      -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


INSERT	INTO DataOutEuroC05HyattLegalTrailer3
		(
		[FieldName],
		[FieldValue]
		)
		(
		SELECT 	DISTINCT
				CompanyLocation,                                                    -- [FieldName]
				COUNT(*)                                                   -- [FieldValue]
		FROM 	DataOutEuroC05HyattLegal
		WHERE 	[mapJobsID] = 423
		AND 	[ErrorFlag] IS NULL
		AND 	[ActionFlag] IS NOT NULL
		GROUP BY
				[CompanyLocation]                                                    -- [FieldName]
		)
		ORDER BY
				[CompanyLocation]


UPDATE	T
SET		[mapEmployersID] 	= 	@intEmployersID,
		[mapJobsID]			=	@intJobsID,
		[mapFileLoadLogID]	=	@intLogLoadID
FROM	DataOutEuroC05HyattLegalTrailer3 AS T
WHERE	[mapJobsID] IS NULL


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

go
dba.stagetodbo
go
