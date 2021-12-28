CREATE PROCEDURE [STAGE].[sp_JobLogic_FBO_Holman_C12_ANSI_834_Delta_Dental_DHMO]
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
Purpose :	This Proc will run Job specific logic for the 834 data feed from FBO-Holman to Delta Dental

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall		11/09/2009

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C12_ANSI_834_Delta_Dental_DHMO]	@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C				numeric

DECLARE	@varIsaID				varchar(15)
DECLARE	@varGsID				varchar(15)
DECLARE	@varStID				varchar(15)

DECLARE	@varBGN08				varchar(2)

DECLARE @vsql  					varchar(1000)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 50
	SET		@intJobsID 			= 1358
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 1
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C12_ANSI_834_Delta_Dental_DHMO'

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET	@varGsID = '1'
SET	@varStID = '0001'

IF	@intAuditMode IS NULL
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

SET	@varBGN08 = ''
IF	@intAuditMode = 1
	SET	@varBGN08 = '4'
ELSE
	IF @intAuditMode = 0
		SET @varBGN08 = '2'
		
		

/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = 'ZZ', 
										@varISA06 = 'HOLMAN', 
										@varISA07 = 'ZZ', 
										@varISA08 = '942411167', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '0', 
										@varISA16 = ':'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = 'HOLMAN', 
										@varGS03 = '942411167', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN					@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varBGN01 = '00', 
										@varBGN08 = @varBGN08, 
										@intSendTimeCode = 1, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numStRecordID = @numStRecordID, 
										@numParentRecordID = @numStRecordID

SET @varLogMsg = '834 Header Mapping'			

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		

/*********************
	REF
*********************/
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intLogLoadID, @intTestMode, 
													@varREF02 = '000000000000PM06385', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						


SET @varLogMsg = '834 Transaction Set Policy'	
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg								

							
/******************
	DTP - File Effective Date
******************/
DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
											@varDTP01			= '382',
											@varDTP03			= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID
						

SET @varLogMsg = '834 File Effective Date'
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							


/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'HOLMAN', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'210610247', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'PMI Dental Health Plan',		--@varN102, 
										'FI',			--@varN103, 
										'952641865',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
SET @varLogMsg = '834 Loop 1000 Mapping'	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 						

/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

SET @varLogMsg = 'Dynamic Mapping'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		834 Conversions
*************************************************************************/
EXEC sp_834_Conversion		@intJobsID


SET @varLogMsg = '834 Conversions for Job'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	834 Field Conversions
*************************************************************************/

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID


SET @varLogMsg = '834 Field Conversions'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
---------------------------------------------------------------------------------------
--  DTP 348 should always be the first day of the month on which the file is sent,
--  the only exception being if the CoverageBeginDate is after the first of the month.
---------------------------------------------------------------------------------------
DECLARE @FirstOfMonth VARCHAR(8)
SET		@FirstOfMonth = LEFT(CONVERT(VARCHAR, GETDATE(), 112)  ,6) + '01'

UPDATE	DO
SET		DTP03_Date_Time_Period		= CONVERT(VARCHAR, dbo.mapMaxDate(DTP03_Date_Time_Period, @FirstOfMonth), 112)
FROM	DataOut834DTP DO
WHERE	DO.mapJobsID				= @intJobsID
	AND DTP01_Date_Time_Qualifier	= '348'

SET @varLogMsg = 'Update DTP date'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/
/*
SET @varLogMsg = 'Prepend Reference Indentification for Member Policy Number'	

-- Prepend Reference Indentification for Member Policy Number
UPDATE	DataOut834REF 
SET		REF02_Reference_Ident	= REPLICATE('0', 12) + 'PM0121' + REF02_Reference_Ident
WHERE	mapjobsID				= @intJobsID
	AND mapSegmentID			= 11
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/

/************************************************
		Convert the Coverage Levels based on the the Relation Type
************************************************/

SET @varLogMsg = 'Convert the Coverage Levels based on the the Relation Type'	

UPDATE	DO
SET		[HD06_Count] =	(SELECT	MAX([DependentRelationID])
						FROM	DataOutSingleBAFFEmployees AS E
						INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
							ON 	EC.[PersonsID] 		= 	E.[PersonsID]
							AND	EC.[ProductsID]		= 	'2'
							AND	EC.[OptionsID]		= 	'11'
						INNER JOIN DataOutSingleBAFFDependents AS D
							ON	D.[PersonsID] 		=	E.[PersonsID]
						INNER JOIN DataOutSingleBAFFDependentCoverage AS DC
							ON	DC.[DependentsID] 	=	D.[DependentsID]
							AND	DC.[ProductsID]		= 	EC.[ProductsID]
							AND	DC.[OptionsID]		= 	EC.[OptionsID]
						WHERE	E.[mapJobsID]		=	@intJobsID
							AND	E.[MapperID] 		= 	DO.[MapperID]	)
FROM	DataOut834HD AS DO
WHERE	DO.[mapJobsID]			= @intJobsID
	AND	DO.[IsSubscriber]		= 1


SET @varLogMsg = 'Convert the Coverage Levels based on the the Relation Type 2'	

UPDATE	DO
SET		[HD05_Coverage_Level_Code] = 
		CASE [CoverageLevelBAFFCode]
			WHEN 1 THEN 'EMP'	
			WHEN 5 THEN 'E6D'								
			WHEN 15 THEN 									
				CASE DR.[eeDependentRelationID]
					WHEN 1 THEN 'E1D'						
					WHEN 2 THEN 'ESP'						
					ELSE [HD05_Coverage_Level_Code]
				END
		END
FROM	DataOut834HD DO
INNER JOIN cameeDependentRelation DR
	ON	DO.[HD06_Count] = DR.[eeDependentRelationID]
WHERE	DO.[mapJobsID]	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

--Clear the HD06 Field
SET @varLogMsg = 'Clear the HD06 Field'	

UPDATE	DO
SET		[HD06_Count]	= NULL
FROM	DataOut834HD DO
WHERE	[mapJobsID]		= @intJobsID
	AND	[HD06_Count]	IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



							
/************************************

	Coding to Add new INS Loops for Policy # changes
	note: This logic was copied from the original C04 interface
	
************************************/


/*************************************************
	Get mapperID for creating new INS loops
*************************************************/

SET @vsql = '
SELECT 	DISTINCT DO.MapperID
FROM 				DataOut834REF DO
INNER JOIN 	ArchiveDataOut834REF ADO 	ON 	DO.[mapJobsID] 				= ADO.[mapJobsid]
            							AND DO.[MapperID] 				= ADO.[MapperID]
            							AND DO.[mapSegmentID]			= ADO.[mapSegmentID]
            							AND DO.[REF02_Reference_Ident] != ADO.[REF02_Reference_Ident]
            							AND	ISNULL(DO.[AdditionalInformation],''OriginalINS'')  = ISNULL(ADO.[AdditionalInformation],''OriginalINS'')
WHERE 		DO.[mapJobsID] = ' + cast(@intJobsID as varchar(10)) + '
AND 		DO.[mapSegmentID] = 11'


/*************************************************
	Mark all current INS Loops AdditionalInformation field
	with 'OriginalINS'.  AdditionalInformation field will be used
	to distinguish between INS Loops
*************************************************/

EXEC	sp_834_MarkAdditionalInfo @intJobsID,'OriginalINS'


/*************************************************
	Add new INS loops for the SQL logic in @vsql
	(Policy Number Changes)
*************************************************/

EXEC	sp_834_AddNew_INS @intJobsID, @vsql, 'OriginalINS','NewINS','OriginalDupINS'

/************************************************
	Increment the Process Order for the NewINS loop
	to make sure it shows 2nd on the file
*************************************************/
SET @varLogMsg = 'Increment the Process Order for the NewINS loop'	

UPDATE	DO
SET		DO.[ProcessOrder]			= DO.[ProcessOrder] + 1
FROM	DataOut834INS DO
WHERE	DO.[mapJobsID]				= @intJobsID
	AND	DO.[AdditionalInformation]	= 'NewINS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************
	Insert DTP 357 Loop for Policy End Date
	(Policy Number Changes)
	Subscriber
*************************************************/
SET @varLogMsg = 'Insert DTP 357 Subscriber'	

INSERT	INTO DataOut834DTP(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[mapLoopID],
	[mapSegmentID],
	[mapDMTableID],
	[LoopRepeatCount],
	[SegmentRepeatCount],
	[IsaRecordID],
	[GsRecordID],
	[StRecordID],
	[ParentRecordID],
	[DTP01_Date_Time_Qualifier],
	[DTP02_Date_Time_Format_Qual],
	[DTP03_Date_Time_Period],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[AdditionalInformation],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
	P.[mapEmployersID],                                               -- [mapEmployersID]
	P.[mapJobsID],                                                    -- [mapJobsID]
	P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
	P.[IsSubscriber],                                                 -- [IsSubscriber]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[mapLoopID],                                                    -- [mapLoopID]
	P.[mapSegmentID],                                                 -- [mapSegmentID]
	111,                                                 -- [mapDMTableID]
	P.[LoopRepeatCount],                                              -- [LoopRepeatCount]
	P.[SegmentRepeatCount],                                           -- [SegmentRepeatCount]
	P.[IsaRecordID],                                                  -- [IsaRecordID]
	P.[GsRecordID],                                                   -- [GsRecordID]
	P.[StRecordID],                                                   -- [StRecordID]
	P.[ParentRecordID],                                               -- [ParentRecordID]
	'357',                             				  -- [DTP01_Date_Time_Qualifier]
	'D8',                   			        	  -- [DTP02_Date_Time_Format_Qual]
--	Cast(dbo.mapGetLastDayOfCurrentMonth (BAFFEM.[LocationChangeDate]) as varchar),                                       -- [DTP03_Date_Time_Period]
	Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (BAFFEM.[LocationChangeDate]),112),                                       -- [DTP03_Date_Time_Period]
	P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
	P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
	P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
	P.[AdditionalInformation],                                        -- [AdditionalInformation]
	P.[CampusProductsID],                                             -- [CampusProductsID]
	P.[CampusOptionsID],                                              -- [CampusOptionsID]
	P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
	10,                                                 -- [ProcessOrder]
	P.[IncludeInFile],                                                -- [IncludeInFile]
	P.[ArchiveData],                                                  -- [ArchiveData]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]

	FROM 	DataOut834DTP P 
	INNER JOIN
		DataOutBAFFEmployees BAFFEM 
		ON 		P.[mapJobsID] 	= 	BAFFEM.[mapJobsID]
		AND		P.[MapperID]	=	BAFFEM.[MapperID]
	WHERE	P.[mapJobsID]= @intJobsID
	AND	P.[IsSubscriber] = 1
	AND	P.[mapSegmentID] = 14
	AND	P.[AdditionalInformation] = 'OriginalDupINS'	
    
	)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************
	Insert DTP 357 Loop for Policy End Date
	(Policy Number Changes)
	Dependent
*************************************************/
SET @varLogMsg = 'Insert DTP 357 Dependent'	

	INSERT	INTO DataOut834DTP(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[mapLoopID],
	[mapSegmentID],
	[mapDMTableID],
	[LoopRepeatCount],
	[SegmentRepeatCount],
	[IsaRecordID],
	[GsRecordID],
	[StRecordID],
	[ParentRecordID],
	[DTP01_Date_Time_Qualifier],
	[DTP02_Date_Time_Format_Qual],
	[DTP03_Date_Time_Period],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[AdditionalInformation],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
	P.[mapEmployersID],                                               -- [mapEmployersID]
	P.[mapJobsID],                                                    -- [mapJobsID]
	P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
	P.[IsSubscriber],                                                 -- [IsSubscriber]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[mapLoopID],                                                    -- [mapLoopID]
	P.[mapSegmentID],                                                 -- [mapSegmentID]
	112,                                                 -- [mapDMTableID]
	P.[LoopRepeatCount],                                              -- [LoopRepeatCount]
	P.[SegmentRepeatCount],                                           -- [SegmentRepeatCount]
	P.[IsaRecordID],                                                  -- [IsaRecordID]
	P.[GsRecordID],                                                   -- [GsRecordID]
	P.[StRecordID],                                                   -- [StRecordID]
	P.[ParentRecordID],                                               -- [ParentRecordID]
	'357',                             				  -- [DTP01_Date_Time_Qualifier]
	'D8',                   			        	  -- [DTP02_Date_Time_Format_Qual]
	Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (BAFFEM.[LocationChangeDate]),112) ,                                       -- [DTP03_Date_Time_Period]
	P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
	P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
	P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
	P.[AdditionalInformation],                                        -- [AdditionalInformation]
	P.[CampusProductsID],                                             -- [CampusProductsID]
	P.[CampusOptionsID],                                              -- [CampusOptionsID]
	P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
	10,                                                 -- [ProcessOrder]
	P.[IncludeInFile],                                                -- [IncludeInFile]
	P.[ArchiveData],                                                  -- [ArchiveData]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]

	FROM 	DataOut834DTP P 
	INNER JOIN	
		DataOutBAFFEmployees BAFFEM
		ON 		P.[mapJobsID] 				= 	BAFFEM.[mapJobsID]
		AND		P.[SubscriberMapperID]		=	BAFFEM.[MapperID]
	INNER JOIN
		DataOutBAFFDependents BAFFDE
		ON		P.[mapJobsID]				=	BAFFDE.[mapJobsID]
		AND		BAFFEM.[PersonsMapperID]	=	BAFFDE.[PersonsMapperID]
	
	WHERE	P.[mapJobsID]= @intJobsID
	AND		P.[IsSubscriber] = 0
	AND		P.[mapSegmentID] = 14
	AND		P.[AdditionalInformation] = 'OriginalDupINS'	
	)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************
	Insert DTP 349 Loop for Policy End Date
	(Policy Number Changes)
	Subscriber
*************************************************/
SET @varLogMsg = 'Insert DTP 349 Subscriber'	


INSERT	INTO DataOut834DTP(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[mapLoopID],
	[mapSegmentID],
	[mapDMTableID],
	[LoopRepeatCount],
	[SegmentRepeatCount],
	[IsaRecordID],
	[GsRecordID],
	[StRecordID],
	[ParentRecordID],
	[DTP01_Date_Time_Qualifier],
	[DTP02_Date_Time_Format_Qual],
	[DTP03_Date_Time_Period],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[AdditionalInformation],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
	P.[mapEmployersID],                                               -- [mapEmployersID]
	P.[mapJobsID],                                                    -- [mapJobsID]
	P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
	P.[IsSubscriber],                                                 -- [IsSubscriber]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[mapLoopID],                                                    -- [mapLoopID]
	P.[mapSegmentID],                                                 -- [mapSegmentID]
	115,                                                 -- [mapDMTableID]
	P.[LoopRepeatCount],                                              -- [LoopRepeatCount]
	P.[SegmentRepeatCount],                                           -- [SegmentRepeatCount]
	P.[IsaRecordID],                                                  -- [IsaRecordID]
	P.[GsRecordID],                                                   -- [GsRecordID]
	P.[StRecordID],                                                   -- [StRecordID]
	P.[ParentRecordID],                                               -- [ParentRecordID]
	'349',                             				  -- [DTP01_Date_Time_Qualifier]
	'D8',                   			        	  -- [DTP02_Date_Time_Format_Qual]
	Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (BAFFEM.[LocationChangeDate]),112),                                       -- [DTP03_Date_Time_Period]
	P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
	P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
	P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
	P.[AdditionalInformation],                                        -- [AdditionalInformation]
	P.[CampusProductsID],                                             -- [CampusProductsID]
	P.[CampusOptionsID],                                              -- [CampusOptionsID]
	P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
	10,                                                 -- [ProcessOrder]
	P.[IncludeInFile],                                                -- [IncludeInFile]
	P.[ArchiveData],                                                  -- [ArchiveData]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]

	FROM 	DataOut834DTP P 
	INNER JOIN
		DataOutBAFFEmployees BAFFEM 
		ON 		P.[mapJobsID] 	= 	BAFFEM.[mapJobsID]
		AND		P.[MapperID]	=	BAFFEM.[MapperID]
	WHERE	P.[mapJobsID]= @intJobsID
	AND	P.[IsSubscriber] = 1
	AND	P.[mapSegmentID] = 48
	AND	P.[AdditionalInformation] = 'OriginalDupINS'	
    
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************
	Insert DTP 349 Loop for Policy End Date
	(Policy Number Changes)
	Dependent
*************************************************/
SET @varLogMsg = 'Insert DTP 349 Dependent'	

	INSERT	INTO DataOut834DTP(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[mapLoopID],
	[mapSegmentID],
	[mapDMTableID],
	[LoopRepeatCount],
	[SegmentRepeatCount],
	[IsaRecordID],
	[GsRecordID],
	[StRecordID],
	[ParentRecordID],
	[DTP01_Date_Time_Qualifier],
	[DTP02_Date_Time_Format_Qual],
	[DTP03_Date_Time_Period],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[AdditionalInformation],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
	P.[mapEmployersID],                                               -- [mapEmployersID]
	P.[mapJobsID],                                                    -- [mapJobsID]
	P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
	P.[IsSubscriber],                                                 -- [IsSubscriber]
	P.[PersonsMapperID],                                              -- [PersonsMapperID]
	P.[DependentsMapperID],                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	P.[mapLoopID],                                                    -- [mapLoopID]
	P.[mapSegmentID],                                                 -- [mapSegmentID]
	116,                                                 -- [mapDMTableID]
	P.[LoopRepeatCount],                                              -- [LoopRepeatCount]
	P.[SegmentRepeatCount],                                           -- [SegmentRepeatCount]
	P.[IsaRecordID],                                                  -- [IsaRecordID]
	P.[GsRecordID],                                                   -- [GsRecordID]
	P.[StRecordID],                                                   -- [StRecordID]
	P.[ParentRecordID],                                               -- [ParentRecordID]
	'349',                             				  -- [DTP01_Date_Time_Qualifier]
	'D8',                   			        	  -- [DTP02_Date_Time_Format_Qual]
	Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (BAFFEM.[LocationChangeDate]),112) ,                                       -- [DTP03_Date_Time_Period]
	P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
	P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
	P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
	P.[AdditionalInformation],                                        -- [AdditionalInformation]
	P.[CampusProductsID],                                             -- [CampusProductsID]
	P.[CampusOptionsID],                                              -- [CampusOptionsID]
	P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
	10,                                                 -- [ProcessOrder]
	P.[IncludeInFile],                                                -- [IncludeInFile]
	P.[ArchiveData],                                                  -- [ArchiveData]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]

	FROM 	DataOut834DTP P 
	INNER JOIN	
		DataOutBAFFEmployees BAFFEM
		ON 		P.[mapJobsID] 				= 	BAFFEM.[mapJobsID]
		AND		P.[SubscriberMapperID]		=	BAFFEM.[MapperID]
	INNER JOIN
		DataOutBAFFDependents BAFFDE
		ON		P.[mapJobsID]				=	BAFFDE.[mapJobsID]
		AND		BAFFEM.[PersonsMapperID]	=	BAFFDE.[PersonsMapperID]
	
	WHERE	P.[mapJobsID]					= 	@intJobsID
	AND		P.[IsSubscriber] 				= 	0
	AND		P.[mapSegmentID] 				= 	48
	AND		P.[AdditionalInformation] 		= 	'OriginalDupINS'	
	)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/*************************************************
	Update REF*1L with old policy # for the terminating Loop
	(Policy Number Changes)
	Subscriber /Dependent
*************************************************/
SET @varLogMsg = 'Update REF*1L with old policy #'	

UPDATE	DO
SET		DO.[REF02_Reference_Ident] = ADO.[REF02_Reference_Ident]
FROM	DataOut834REF DO
		INNER JOIN	ArchiveDataOut834REF ADO
		ON	DO.[mapJobsID] 			= 	ADO.[mapJobsID]
		AND	DO.[MapperID] 			=	ADO.[MapperID]
		AND	DO.[mapSegmentID]		=	ADO.[mapSegmentID]
		AND	DO.[mapDMTableID]		=	ADO.[mapDMTableID]
WHERE	DO.[mapJobsID]				=	@intJobsID
AND		DO.[AdditionalInformation] 	= 	'OriginalDupINS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************
	Update DTP356 with the date sent last for the terminating loop
	(Policy Number Changes)
	Subscriber / Dependent
*************************************************/
SET @varLogMsg = 'Update DTP356 with the date sent last for the terminating loop'	

UPDATE	DO
SET		DO.[DTP03_Date_Time_Period] = ADO.[DTP03_Date_Time_Period]
FROM	DataOut834DTP DO
		INNER JOIN ArchiveDataOut834DTP ADO
		ON	DO.[mapJobsID] 				= 	ADO.[mapJobsID]
		AND	DO.[MapperID] 				=	ADO.[MapperID]
		AND	DO.[mapSegmentID]			=	ADO.[mapSegmentID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] 		= 	'OriginalDupINS'	
AND		DO.[mapSegmentID] 				= 	14
AND		DO.[DTP01_Date_Time_Qualifier] 	= 	'356'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************
	Update DTP348 with the date sent last for the terminating loop
	(Policy Number Changes)
	Subscriber / Dependent
*************************************************/
SET @varLogMsg = 'Update DTP348 with the date sent last for the terminating loop'	

UPDATE	DO
SET		DO.[DTP03_Date_Time_Period] = ADO.[DTP03_Date_Time_Period]
FROM	DataOut834DTP DO
		INNER JOIN ArchiveDataOut834DTP ADO
		ON	DO.[mapJobsID] 				= 	ADO.[mapJobsID]
		AND	DO.[MapperID] 				=	ADO.[MapperID]
		AND	DO.[mapSegmentID]			=	ADO.[mapSegmentID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] 		= 	'OriginalDupINS'	
AND		DO.[mapSegmentID] 				= 	48
AND		DO.[DTP01_Date_Time_Qualifier] 	= 	'348'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = '834 Pre Track Changes Job Logic'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/*************************************************************************
	834 Track Changes
*************************************************************************/
EXEC sp_TrackChanges_834_Standard	@intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode
					

SET @varLogMsg = '834 Track Changes'	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg					



/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/

/*************************************************
	Remove INS Loops which were added back as terms and not older than 30 days.
	This will remove the "3rd" loop which not split into 2 INS loops this time since the
	Policy # change occured on a previous file.
	(Policy Number Changes)
*************************************************/
SET @varLogMsg = 'Remove INS Loops which were added back as terms and not older than 30 days'

UPDATE	DO
SET		DO.[IncludeInFile] = 15
FROM	DataOut834INS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = 'OriginalINS'
AND 	MapperID in
		(
			SELECT 	MapperID 
			FROM	DataOut834INS
			WHERE 	mapJobsID 	= 	@intJobsID
			GROUP BY MapperID
			HAVING Count(*) = 3
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

 -- Remove entire Transaction from the file where INS.IncludeInFile = 15....  
 -- Force Joins to Additional Information while applying this logic. (Last parameter)
EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, @intJobsID, 'DataOut834INS',15, 1 --Join on AdditionalInformation


/*************************************************
	Remove Extra DTP 349 added back from archive on any 'OriginalDupINS' or 'NewINS'
	(Policy Number Changes)
*************************************************/
SET @varLogMsg = 'Remove Extra DTP 349 added back from archive on any OriginalDupINS or NewINS'

UPDATE	DO
SET		DO.[IncludeInFile] = 16
FROM	DataOut834DTP 	DO
WHERE	DO.[mapJobsID] = @intJobsID
AND 	DO.[ProcessOrder] != 10
AND 	DO.[DTP01_Date_Time_Qualifier] = '349'
AND 	DO.[AdditionalInformation] != 'OriginalINS'
AND		DO.[IncludeInFile] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************
	Remove INS for Terms over 30 days - 'OriginalDupIns'
	(Policy Number Changes)
*************************************************/
SET @varLogMsg = 'Remove INS for Terms over 30 days - OriginalDupIns'
		
UPDATE	INS
SET		INS.[IncludeInFile] = 17
FROM	DataOut834INS INS
		INNER JOIN	DataOut834DTP DTP 
		ON	INS.[mapJobsID]				= 	DTP.[mapJobsID]
		AND	INS.[MapperID] 				=	DTP.[MapperID]
		AND	INS.[AdditionalInformation]	= 	DTP.[AdditionalInformation]

WHERE	INS.[mapJobsID] = @intJobsID
AND		INS.[AdditionalInformation] = 'OriginalDupINS'
AND		DTP.[DTP01_Date_Time_Qualifier] 	= '349'
AND		DTP.[IncludeInFile]	= 1   -- TD #143 (BAEDI)
AND		DateAdd(d,30,Cast(DTP.[DTP03_Date_Time_Period] as datetime)) < Getdate()
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = '834 Post Track Changes Job Logic'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************
	TD #1518 - Correct HD Code for any records in the NewINS loop
	with a term date.  These cannot be 024.
*************************************************/
SET @varLogMsg = 'Repair HD01 - NewINS'

UPDATE	HD
SET	[HD01_Maintenance_Type_Code] = '030'
FROM	DataOut834HD HD
	INNER JOIN DataOut834DTP DTP348
		ON 	DTP348.[mapJobsID] = HD.[mapJobsID]
		AND 	DTP348.[PersonsMapperID] = HD.[PersonsMapperID]
		AND	DTP348.[AdditionalInformation] = HD.[AdditionalInformation]
		AND	DTP348.[DTP01_Date_Time_Qualifier] = '348'
	INNER JOIN DataOut834DTP DTP349
		ON 	DTP349.[mapJobsID] = HD.[mapJobsID]
		AND 	DTP349.[PersonsMapperID] = HD.[PersonsMapperID]
		AND	DTP349.[AdditionalInformation] = HD.[AdditionalInformation]
		AND	DTP349.[DTP01_Date_Time_Qualifier] = '349'
		--AND	DTP348.[DTP03_Date_Time_Period] = DTP349.[DTP03_Date_Time_Period]
WHERE	HD.[mapJobsID]  = @intJobsID
AND	HD.[AdditionalInformation] = 'NewINS'
AND	HD.[ActionFlag] != 'T'
AND	DTP348.[AdditionalInformation] = 'NewINS'
AND	DTP349.[AdditionalInformation] = 'NewINS'
AND	HD.[HD01_Maintenance_Type_Code] = '024'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
/*************************************************
	TD #1518 - Correct HD Code for any records HD Loop
	where no Term date is present on the file but HD01 = '024'
*************************************************/
SET @varLogMsg = 'Repair HD01 - No DTP349'

UPDATE 	HD
SET	HD01_Maintenance_Type_Code = '030'
FROM 	DataOut834HD HD
where 	HD.mapJobsID = 468
AND 	HD.[HD01_Maintenance_Type_Code] = '024' 
AND 	HD.[IncludeInFile] = 1
AND 	HD.PersonsMapperID in
	(
		Select PersonsMapperID
		from dataout834DTP DTP
		where DTP.PersonsMapperID = HD.PersonsMapperID
		and DTP.[DTP01_Date_Time_Qualifier] = '348'
		--and DTP.[AdditionalInformation] = 'OriginalINS'
		AND DTP.[AdditionalInformation] = HD.[AdditionalInformation]
		AND IncludeInFile = 1
	)
AND 	HD.PersonsMapperID not in
	(	
		Select PersonsMapperID
		from dataout834DTP DTP
		where DTP.PersonsMapperID = HD.PersonsMapperID
		and DTP.[DTP01_Date_Time_Qualifier] = '349'
		--and DTP.[AdditionalInformation] = 'OriginalINS'
		AND DTP.[AdditionalInformation] = HD.[AdditionalInformation]
		AND IncludeInFile = 1
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID


/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID


/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID


SET @varLogMsg = '834 Trailer Records'
		
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the RecordID's (ParentRecordID)

-- Modified to force joining on AdditionalInformation due to having 2 INS loops
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
									@intJobsID, 
									8, -- 8 is the INS Loop
									0, -- Not recursing
									1  -- Join all on AdditionalInformation


SET @varLogMsg = '834 Update Linked RecordIDs'
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		

/************************
Update the Count for SE
************************/
					
EXEC sp_834_UpdateCountForSE		@intEmployersID, 
					@intJobsID
				
									
SET @varLogMsg = '834 Update Count for SE'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
		"we want the 348 date to be the first of the month that a change occurs, 
		and for the dependent, the 348 date would be the actual date"
		DTP03_Date_Time_Period
************************/
/*
UPDATE	DODTPE
SET		[DTP03_Date_Time_Period] = LEFT(DODTPN.[DTP03_Date_Time_Period], 6) + '01'
FROM	DataOut834DTP AS DODTPN
		INNER JOIN DataOut834DTP AS DODTPE
			ON 	DODTPE.[mapJobsID] 					= 	DODTPN.[mapJobsID]
			AND DODTPE.[PersonsMapperID] 			= 	DODTPN.[PersonsMapperID]
			AND	DODTPE.[DTP01_Date_Time_Qualifier] 	= 	'348'
			AND	ISNULL(DODTPE.[ActionFlag], '') 	!= 	'N'
WHERE	DODTPN.[mapJobsID] = @intJobsID
AND		DODTPN.[IsSubscriber] = 0
AND		DODTPN.[DTP01_Date_Time_Qualifier] = '348'
AND		ISNULL(DODTPN.[ActionFlag], '') = 'N'
*/

RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN