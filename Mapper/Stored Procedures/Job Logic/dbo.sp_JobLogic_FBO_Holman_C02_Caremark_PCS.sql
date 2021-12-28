CREATE PROCEDURE [stage].[sp_JobLogic_FBO_Holman_C02_Caremark_PCS]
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
Purpose :	This Proc will run Job specific logic for the Proprietary
			data feed from FBO Holman to Caremark PCS

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				01/13/2004

History:	Thuy Bui				10/13/2004	Created
			Thuy Bui				04/05/2005	Moved the stamping of TerminationDate value to after track changes
												so that the records will not err out because of New record w/ term date.
												
			Richard W Collins		08/02/2006	Modified
												Converted to DP.NET
												
			Gopala					12/11/2006	Modified
												Corrected Effective Date logic (TD #1969)
			
			Gopala					02/08/2007	Modified
												Corrected MemberID logic in Track Changes (TD #2121)
												
			Gopala					10/18/2007	Modified TD #2575
												Added additional logic to MemberID in track changes to prevent data overflow
												
			Sean Macklin			03-Dec-2010	QC 109908
												Modified Group codes.

			Sean Macklin			01-Jan-2011	Modified
												Fixed update of Termination Date and fixed padding of Dependent Order.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 50
SET		@intJobsID 			= 463
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C02_Caremark_PCS]	@intEmployersID, 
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
DECLARE @dteBeginDate			smalldatetime
DECLARE @intCountParticipant	int
DECLARE @varJobType				varchar(30)
DECLARE @intTemp				int
DECLARE @varType				varchar(30)

DECLARE @intBaseYear			int
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 50
	SET		@intJobsID 			= 463
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C02_Caremark_PCS'
SET @intBaseYear = 2000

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
		Dependent
*************************************************************************/
INSERT	INTO DataOutFBOHolmanC02AdvancePCSDetail
		(
		[mapEmployersID]	,
		[mapJobsID]		  	,
		[mapFileLoadLogID]	,
		[PersonsID]		  	,
		[SubscriberMapperID],
		[IsSubscriber]	  	,
		[PersonsMapperID]	,
		[DependentsMapperID],
		[MapperID]			,
		[Group]				,
		[MemberID]			,
		[PersonCode]		,
		[Relationship]		,
		[LastName]			,
		[FirstName]			,
		[MiddleInitial]		,
		[SexCode]			,
		[DateOfBirth]		,
		[Address1]			,
		[Address2]			,
		[City]				,
		[State]				,
		[Zip1]				,
		[Zip2]				,
		[PhoneNumber]		,
		[FamilyID]			,
		[EffectiveDate]		,
		[TerminationDate]	,
		[ProductBAFFCode]	,	
		[OptionBAFFCode]	,
		[CoverageLevelBAFFCode],
		[SSN]				,
		[DependentOrderID]	,
		[CampusProductsID]	,
		[CampusOptionsID]	,
		[CampuseeCoverageLevelsID],
		[ProcessOrder]		,
		[IncludeInFile]		,
		[ArchiveData]		,
		[ErrorFlag]			,
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				@intEmployersID			,
				@intJobsID		  		,
				@intLogLoadID			,
				P.[PersonsID]		  	,
				P.[MapperID]			,
				'0'	  					,
				P.[MapperID]			,
				D.[MapperID]			,
				D.[MapperID]			,
				Case  When SUBSTRING(EL.[EmployerKey], 3, 1) = '1' And OPT.EmployerKey In ('21','22','23','24','25','26')
					Then '7' + SUBSTRING(EL.[EmployerKey], 4, 2)
					Else SUBSTRING(EL.[EmployerKey], 3, 3)
				End,				
				P.[SSN]			,
				Case When D.[DependentOrder] < 10 Then '0' + CAST(D.[DependentOrder] AS varchar)
					 Else CAST(D.[DependentOrder] AS varchar)
				End,
				D.[eeDependentRelationID],
				D.[LastName]			,
				D.[FirstName]			,
				D.[MiddleName]			,
				D.[eeGenderID]			,
				D.[DateOfBirth]			,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
					ELSE D.[Address]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address2]
					ELSE D.[Address2]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[City]
					ELSE D.[City]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[State]
					ELSE D.[State]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,
				D.[HomePhone]			,
--				D.[SSN]					,
				P.[SSN]					,
				DC.[CoverageBeginDate]	,
				DC.[CoverageEndDate]	,	
				PROD.[EmployerKey]		,	
				OPT.[EmployerKey]		,
				PC.[eeCoverageLevelsID]	,
				P.[SSN]					,
				Case When D.[DependentOrder] < 10 Then '0' + CAST(D.[DependentOrder] AS varchar)
					 Else CAST(D.[DependentOrder] AS varchar)
				End,
				PC.[ProductsID]			,
				PC.[OptionsID]			,
				PC.[eeCoverageLevelsID]	,
				NULL					,
				1						,
				1						,
				NULL					,
				NULL
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 	AS PC	ON 	PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts 			AS PROD	ON 	PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions 			AS OPT	ON 	OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN Dependents50			AS D	ON 	D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage50	AS DC	ON 	DC.[DependentsID] = D.[DependentsID]
														AND	DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE	P.[mapJobsID] = @intJobsID 
		AND 	EL.[LocationFlag] = 0
		AND		PROD.[EmployerKey] = '4'
		AND		OPT.[OptOutFlag] = 0
		)
		
		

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
		Zip
*************************************************************************/
UPDATE	DO
SET		[Zip2] = Null
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip2]))) < 10


UPDATE	DO
SET		[Zip2] = RIGHT([Zip2], 4)
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip2]))) = 10


/*************************************************************************
		MemberID
*************************************************************************/
UPDATE	DO
SET		[MemberID] = 	CASE WHEN LEN([MEMBERID]) < 15   -- logic to prevent data overflow TD #2575
					THEN [MemberID] + [DependentOrderID] 
					ELSE [MemberID]
				END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		Relationship
*************************************************************************/
UPDATE	DO
SET		[Relationship] = 
			CASE
				WHEN CAST([PersonCode] AS int) < 3 THEN CAST(CAST([PersonCode] AS int) AS varchar)
				ELSE '3'
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'
SET @varTableName = 'DataOutFBOHolmanC02AdvancePCSDetail'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate', 	112

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'MemberID', 	'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'PhoneNumber', 	'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'FamilyID', 	'-', ''



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		EffectiveDate
*************************************************************************/

UPDATE	DO
SET		[EffectiveDate] = 
			CASE 
				WHEN	CAST(YEAR(CAST([EffectiveDate] AS datetime)) AS int)	< 	@intBaseYear THEN
							'0' + 
							SUBSTRING([EffectiveDate], 3, 2) + 
							RIGHT([EffectiveDate], 4)
				ELSE	'1' + 
						SUBSTRING([EffectiveDate], 3, 2) + 
						RIGHT([EffectiveDate], 4)
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		TerminationDate
*************************************************************************/
UPDATE	DO
SET		[TerminationDate] = 
			CASE 
				WHEN	CAST(YEAR(CAST([TerminationDate] AS datetime)) AS int)	< 	@intBaseYear THEN
							'0' + 
							SUBSTRING([TerminationDate], 3, 2) + 
							RIGHT([TerminationDate], 4)
				ELSE	'1' + 
						SUBSTRING([TerminationDate], 3, 2) + 
						RIGHT([TerminationDate], 4)
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		(
			[TerminationDate] IS NOT NULL AND
			LEN([TerminationDate]) = 8
		)


/*************************************************************************
		Relationship
*************************************************************************/
UPDATE	DO
SET		[Relationship] = '3'
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST([Relationship] AS int) > 3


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
		
		SET	@varTableName = 'DataOutFBOHolmanC02AdvancePCSDetail'
		
		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'TerminationDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '4',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 112
		
		
		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'TerminationDate',
										@intCoverageDate		= 2,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '4',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 112
		
		
			
		UPDATE	DO
		SET		TerminationDate = Convert (Char, GetDate(),112)
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		WHERE	DO.[mapJobsID] = @intJobsId
		AND		DO.[mapEmployersID] = @intEmployersId
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[TerminationDate] = '9999999'	
		
		/*************************************************************************
				TerminationDate
		*************************************************************************/
		UPDATE	DO
		SET		[TerminationDate] = 
					CASE 
						WHEN	CAST(YEAR(CAST([TerminationDate] AS datetime)) AS int)	< 	@intBaseYear THEN
									'0' + 
									SUBSTRING([TerminationDate], 3, 2) + 
									SUBSTRING(TerminationDate, 5,4)
						ELSE	'1' + 
								SUBSTRING([TerminationDate], 3, 2) + 
								SUBSTRING(TerminationDate, 5,4)
					END
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ActionFlag] = 'T'
		AND		(
					[TerminationDate] IS NOT NULL AND
					LEN([TerminationDate]) = 8
				)
		
		/*********************************************************************************************	
			Richard W Collins	5/17/2005
			
		 	Retrieve old group ID from terminated record per TD #3927
		**********************************************************************************************/		
		UPDATE	DO
		SET		DO.[Group] = ADO.[Group]
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
				INNER JOIN ArchiveDataOutFBOHolmanC02AdvancePCSDetail AS ADO
					ON 	ADO.[MapperID] 						= DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		(
					DO.[TerminationDate] IS NOT NULL AND		
					DO.[TerminationDate] != '9999999'
				)
		
		
			
		/**********************************************************************************************	
				Richard W Collins	5/17/2005
		
				Only send termination record once - Modified to remove code keeping term record on file.
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
				INNER JOIN ArchiveDataOutFBOHolmanC02AdvancePCSDetail AS ADO
					ON 	ADO.[MapperID] 						= DO.[MapperID]
					AND	ISNULL(ADO.[TerminationDate], '') 	= ISNULL(DO.[TerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		(
					DO.[TerminationDate] IS NOT NULL AND		
					DO.[TerminationDate] != '9999999'
				)
		-- Removed per TD #3927
		--AND		DO.[ActionFlag] = 'T'



		/**********************************************************************************************	
				Holman-C02-Caremark: Are old addresses being sent on termination records?
		**********************************************************************************************/
		UPDATE	DO
		SET		[Group]			=	Case  When SUBSTRING(EL.[EmployerKey], 3, 1) = '1' And DO.OptionBAFFCode In ('21','22','23','24','25','26')
										Then '7' + SUBSTRING(EL.[EmployerKey], 4, 2)
										Else SUBSTRING(EL.[EmployerKey], 3, 3)
									End,				
				[MemberID]		=	P.[SSN],
				[LastName]		=	P.[LastName],
				[FirstName]		=	P.[FirstName],
				[MiddleInitial]	=	P.[MiddleName],
				[SexCode]		=	P.[eeGenderID],
				[DateOfBirth]	=	P.[DateOfBirth],
				[Address1]		=	P.[Address],
				[Address2]		=	P.[Address2],
				[City]			=	P.[City],
				[State]			=	P.[State],
				[Zip1]			=	P.[Zip],
				[Zip2]			=	P.[Zip],
				[PhoneNumber]	=	P.[HomePhone],
				[SSN]			=	P.[SSN]
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
				INNER JOIN Persons50 AS P				ON	P.[mapJobsID]				=	DO.[mapJobsID]
														AND	P.[MapperID]				=	DO.[MapperID]
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[DependentsMapperID] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


		UPDATE	DO
		SET		[Group]				=	Case  When SUBSTRING(EL.[EmployerKey], 3, 1) = '1' And DO.OptionBAFFCode In ('21','22','23','24','25','26')
											Then '7' + SUBSTRING(EL.[EmployerKey], 4, 2)
											Else SUBSTRING(EL.[EmployerKey], 3, 3)
										End,				
				[MemberID]			=	P.[SSN],
				[PersonCode]		=	Case When D.[DependentOrder] < 10 Then '0' + CAST(D.[DependentOrder] AS varchar)
											 Else CAST(D.[DependentOrder] AS varchar)
										End,
				[Relationship]		=	CAST(D.[eeDependentRelationID] AS varchar),
				[LastName]			=	D.[LastName],
				[FirstName]			=	D.[FirstName],
				[MiddleInitial]		=	D.[MiddleName],
				[SexCode]			=	D.[eeGenderID],
				[DateOfBirth]		=	D.[DateOfBirth],
				[Address1]			=
						CASE
							WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
							ELSE D.[Address]
						END,
				[Address2]			=
						CASE
							WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address2]
							ELSE D.[Address2]
						END,
				[City]			=
						CASE
							WHEN D.[SameAddressAsPerson] = 1 THEN P.[City]
							ELSE D.[City]
						END,
				[State]			=
						CASE
							WHEN D.[SameAddressAsPerson] = 1 THEN P.[State]
							ELSE D.[State]
						END,
				[Zip1]			=
						CASE
							WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
							ELSE D.[Zip]
						END,
				[Zip2]			=
						CASE
							WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
							ELSE D.[Zip]
						END,
				[PhoneNumber]		=	D.[HomePhone],
				[SSN]				=	P.[SSN],
				[DependentOrderID]	=	Case When D.[DependentOrder] < 10 Then '0' + CAST(D.[DependentOrder] AS varchar)
											 Else CAST(D.[DependentOrder] AS varchar)
										End
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
				INNER JOIN Persons50 AS P				ON	P.[mapJobsID]				=	DO.[mapJobsID]
														AND	P.[MapperID]				=	DO.[PersonsMapperID]
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN Dependents50			AS D	ON 	D.[mapJobsID]				=	P.[mapJobsID]
														AND	D.[EmployersID]				=	P.[EmployersID]
														AND	D.[PersonsID] 				= 	P.[PersonsID]
														AND	D.[MapperID]				=	DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[DependentsMapperID] IS NOT NULL
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


		/*************************************************************************
		CONVERSION
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID


		/*************************************************************************
				Zip
		*************************************************************************/
		UPDATE	DO
		SET		[Zip2] = Null
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		LEN(LTRIM(RTRIM([Zip2]))) < 10
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'

		UPDATE	DO
		SET		[Zip2] = RIGHT([Zip2], 4)
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		LEN(LTRIM(RTRIM([Zip2]))) = 10
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'

		/*************************************************************************
				MemberID
		*************************************************************************/
   
		UPDATE	DO
		SET		[MemberID] = 	CASE WHEN LEN([MEMBERID]) < 15   -- logic to prevent data overflow TD #2575
							THEN [MemberID] + [DependentOrderID] 
							ELSE [MemberID]
						END
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		--TD #2121 (Only if no errors - to prevent data overflow
		AND		DO.[ErrorFlag] IS NULL
		AND 	DO.[MemberID] IS NOT NULL

		/*************************************************************************
				Relationship
		*************************************************************************/
		UPDATE	DO
		SET		[Relationship] = 
					CASE
						WHEN CAST([PersonCode] AS int) < 3 THEN CAST(CAST([PersonCode] AS int) AS varchar)
						ELSE '3'
					END
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'

		/*************************************************************************
		BUSINESS RULE
		*************************************************************************/
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 		112

		EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'MemberID', 	'-', ''
		EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'PhoneNumber', 	'-', ''
		EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'FamilyID', 	'-', ''


		/*************************************************************************
				Relationship
		*************************************************************************/
		UPDATE	DO
		SET		[Relationship] = '3'
		FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		CAST([Relationship] AS int) > 3
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	


/*************************************************************************
		TerminationDate
*************************************************************************/
UPDATE	DO
SET		[TerminationDate] = REPLICATE('9', 7)
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[TerminationDate] IS NULL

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

--Get the Date Of the Last Success
SET 	@dteBeginDate = GetDate()


--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC02AdvancePCSHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutFBOHolmanC02AdvancePCSHeader --
************************************************************/
INSERT	INTO DataOutFBOHolmanC02AdvancePCSHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[RecordType],
		[Carrier],
		[CarrierName],
		[CreationDate],
		[CreationTime],
		[DataType],
		[Version],
		[RecordLength],
		[EOR]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                    	-- [RecordID]
				'1',                                                   			-- [RecordType]
				'3077',                                                      	-- [Carrier]
				'HOLMAN ENTERPRISES',                                           -- [CarrierName]
				@dteBeginDate,                                                 	-- [CreationDate]
				@dteBeginDate,                                          	    -- [CreationTime]
				'MEM',                                                  		-- [DataType]
				'4.0',                                                  		-- [Version]
				'1000',                                                 		-- [RecordLength]
				'*'                                                          	-- [EOR]
		)
		
		
SET	@varTableName = 'DataOutFBOHolmanC02AdvancePCSHeader'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CreationDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CreationTime', 	108


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'CreationTime', ':', ''


/*************************************************************************
		CreationDate
*************************************************************************/
SET @varLogMsg = 'HEADER / TRAILER'	

UPDATE	DO
SET		[CreationDate] = 
			CASE 
				WHEN	CAST(YEAR(CAST([CreationDate] AS datetime)) AS int)		< 	@intBaseYear THEN
							'0' + 
							SUBSTRING([CreationDate], 3, 2) + 
							RIGHT([CreationDate], 4)
				ELSE	'1' + 
						SUBSTRING([CreationDate], 3, 2) + 
						RIGHT([CreationDate], 4)
			END
FROM	DataOutFBOHolmanC02AdvancePCSHeader AS DO
WHERE	[mapJobsID] = @intJobsID


/**********************
*****	Trailer  ******
**********************/
--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC02AdvancePCSDetail
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
	

--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC02AdvancePCSTrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutFBOHolmanC02AdvancePCSTRAILER --
************************************************************/
INSERT	INTO DataOutFBOHolmanC02AdvancePCSTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[RecordType],
		[Carrier],
		[TotalRecords],
		[TotalChanges],
		[EOR]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				'9',                                                   			-- [RecordType]
				'3077',                                                      	-- [Carrier]
				CAST(@intCountParticipant AS varchar),                          -- [TotalRecords]
				CAST(@intCountParticipant AS varchar),                          -- [TotalChanges]
				'*'                                                         	-- [EOR]
		)




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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