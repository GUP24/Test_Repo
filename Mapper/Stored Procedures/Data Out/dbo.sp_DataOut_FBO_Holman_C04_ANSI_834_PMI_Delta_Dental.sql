   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DataOut_FBO_Holman_C04_ANSI_834_PMI_Delta_Dental]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DataOut_FBO_Holman_C04_ANSI_834_PMI_Delta_Dental]
GO



CREATE PROCEDURE [dbo].[sp_DataOut_FBO_Holman_C04_ANSI_834_PMI_Delta_Dental]
								(
								@intEmployersID 	as int, 
								@intJobsID 		as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Sapient P02 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		08/20/2002

History:	Nathan Johnson		02/04/2004	Created

			Thuy Bui		02/13/2004	Modified
			Change UnumProvident Campus to upper case

			Nathan Johnson		04/30/2004	Modified
			Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

			Richard W Collins	02/23/2005	Modified
			Removed hyphen from Loop 1000C, N104 per TD#3304
			
			Richard W Collins	07/21/2005	Modified
			Per QB item #191, ISD 2005.05
			Added 2 INS loops for Policy # changes
			
			Richard W Collins	09/09/2005	Modified
			Fixed logic in DTP349 inclusion.  TD #143 (BAEDI)
			
			Richard W Collins	03/17/2006	Modified	TD #1172 (BAEDI)
			Corrected logic for HD04 CoverageLevel 1 

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_Interface_Sapient_P02_SemiMonthly_Payroll @intEmployersID, @intJobsID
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

DECLARE @varCurrentDate			varchar(25)

DECLARE @vsql  					varchar(1000)
--DECLARE @paramDef 				nvarchar(200)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 	= 24, 
		@intJobsID 			= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON

--SET	@varIsaID = '000000001'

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
		

/*************************************************************************
CLEAR MAP ERROR'S TABLE and other DataOut Tables
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = 'ZZ', 
										@varISA06 = 'DDHOLMAN', 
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
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = 'DDHOLMAN', 
										@varGS03 = '942411167', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varBGN01 = '00', 
						@varBGN08 = @varBGN08, 
						@intSendTimeCode = 1, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID


/*********************
	BGN
*********************/

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intFileLoadLogID, @intTestMode, 
													@varREF02 = '000000000000PM012170001', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '382',
											-- @varDTP03			= '20000101',
											@varDTP03			= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID


/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 		--@varN101, 
										'HOLMAN', 	--@varN102, 
										'ZZ', 		--@varN103, 
										'210610247', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'PMI Dental Health Plan',--@varN102, 
										'FI',			--@varN103, 
										'952641865',		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',			--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',			--@varN103, 
														'010278678',		--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							1







/*******************************************************************************/

--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
							@intJobsID

-- Prepend Reference Indentification for Member Policy Number
UPDATE DataOut834REF 
SET REF02_Reference_Ident = REPLICATE('0', 12) + 'PM0121' + REF02_Reference_Ident
WHERE mapjobsID = @intJobsID
AND mapSegmentID = 11


/************************************************
		Convert the Coverage Levels based on the the Relation Type
************************************************/
UPDATE	DO
SET	[HD06_Count] = 
	(SELECT 	MAX([DependentRelationID])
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
		WHERE	E.[mapJobsID]	=	@intJobsID
		AND		E.[MapperID] 	= 	DO.[MapperID]
		)
FROM	DataOut834HD AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] =1


UPDATE	DO
SET	[HD05_Coverage_Level_Code] = 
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
			ON DO.[HD06_Count] = DR.[eeDependentRelationID]
WHERE	DO.[mapJobsID] = @intJobsID


--Clear the HD06 Field
UPDATE	DO
SET		[HD06_Count] = NULL
FROM	DataOut834HD DO
WHERE	[mapJobsID] = @intJobsID
AND		[HD06_Count] IS NOT NULL




							
/************************************

	Coding to Add new INS Loops for Policy # changes
	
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
UPDATE	DO
SET		DO.[ProcessOrder] = DO.[ProcessOrder] + 1
FROM	DataOut834INS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = 'NewINS'


/*************************************************
	Insert DTP 357 Loop for Policy End Date
	(Policy Number Changes)
	Subscriber
*************************************************/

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


/*************************************************
	Insert DTP 357 Loop for Policy End Date
	(Policy Number Changes)
	Dependent
*************************************************/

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


	
/*************************************************
	Insert DTP 349 Loop for Policy End Date
	(Policy Number Changes)
	Subscriber
*************************************************/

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

/*************************************************
	Insert DTP 349 Loop for Policy End Date
	(Policy Number Changes)
	Dependent
*************************************************/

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
	

/*************************************************
	Update REF*1L with old policy # for the terminating Loop
	(Policy Number Changes)
	Subscriber /Dependent
*************************************************/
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



/*************************************************
	Update DTP356 with the date sent last for the terminating loop
	(Policy Number Changes)
	Subscriber / Dependent
*************************************************/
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


/*************************************************
	Update DTP348 with the date sent last for the terminating loop
	(Policy Number Changes)
	Subscriber / Dependent
*************************************************/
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
		



--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intFileLoadLogID,
									@intAuditMode
	
/*************************************************
	Remove INS Loops which were added back as terms and not older than 30 days.
	This will remove the "3rd" loop which not split into 2 INS loops this time since the
	Policy # change occured on a previous file.
	(Policy Number Changes)
*************************************************/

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

 -- Remove entire Transaction from the file where INS.IncludeInFile = 15....  
 -- Force Joins to Additional Information while applying this logic. (Last parameter)
EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, @intJobsID, 'DataOut834INS',15, 1 --Join on AdditionalInformation


/*************************************************
	Remove Extra DTP 349 added back from archive on any 'OriginalDupINS' or 'NewINS'
	(Policy Number Changes)
*************************************************/
UPDATE	DO
SET		DO.[IncludeInFile] = 16
FROM	DataOut834DTP 	DO
WHERE	DO.[mapJobsID] = @intJobsID
AND 	DO.[ProcessOrder] != 10
AND 	DO.[DTP01_Date_Time_Qualifier] = '349'
AND 	DO.[AdditionalInformation] != 'OriginalINS'
AND		DO.[IncludeInFile] = 1


/*************************************************
	Remove INS for Terms over 30 days - 'OriginalDupIns'
	(Policy Number Changes)
*************************************************/
		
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



/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = @varStID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varGE02 = @varGsID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numParentRecordID = @numGsRecordID--@numIsaRecordID

/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varIEA02 = @varIsaID,
						@numIsaRecordID = @numIsaRecordID


/************************
Update the RecordID's (ParentRecordID)

-- Modified to force joining on AdditionalInformation due to having 2 INS loops
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
									@intJobsID, 
									8,--8 is the INS Loop
									0, -- Not recursing
									1  -- Join all on AdditionalInformation

EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID
								

--Archive the data in the Tables
EXEC sp_br_Archive834DataOut		@intJobsID,
									@intTestMode


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Invalid NULL for AuditMode'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

