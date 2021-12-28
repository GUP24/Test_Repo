CREATE PROCEDURE stage.sp_JobLogic_Orion_P01_Payroll_ADP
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

Authors	:	Thuy Bui			12/12/2006
			Gopala				1/12/2007	Modified
								Added logic to update BenefitParticipation (TD #1972)
								Changed Track Changes to add back terms (TD #1972)

			Gopala				3/1/2007 Modified
								Changed Track change logic to add back changes and terms.
								Added code to map BenefitParticipation to '~' for Track changes
								TD #2179
								
								Added logic to Add back Changes and Terms. Two files will be created -
								One for changes and one for deletions. 
History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 95
SET		@intJobsID 			= 990
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Orion_P01_Payroll_ADP]	@intEmployersID, 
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

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 95
	SET		@intJobsID 			= 990
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Orion_P01_Payroll_ADP'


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
		FirstFile Customization
*************************************************************************/
DECLARE @vcFirstFile	varchar(255)

SET @varLogMsg = 'FirstFile Customization'

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'FirstFile',  	@vcFirstFile OUTPUT

IF ISNULL(@vcFirstFile, 0) = 1
	BEGIN
		UPDATE	DO
		SET		[ErrorFlag] = 2
		FROM	DataOutOrionP01PayrollADP AS DO
				INNER JOIN camOptions AS OPT	ON	OPT.[ProductsID]	= 	DO.[CampusProductsID]
												AND	OPT.[OptionsID]		=	DO.[CampusOptionsID]
												AND	OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
	

		UPDATE	tn
		SET		[Value] = '0'
		FROM	mapJobsRegistry AS tn
		WHERE	[mapJobsID] = @intJobsID
		AND		[KeyValue] = 'FirstFile'
		AND		[Value] != '0'


		IF @@ERROR !=0
			BEGIN
				SET @intError = 10

				GOTO ERRORHANDLER
			END
	END


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/
/************************************************************
		Insert the Data into  DataOutOrionP01PayrollADP
		for people w/ Prod 37 and/or 40
************************************************************/
INSERT	INTO DataOutOrionP01PayrollADP
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CoCode],
		[FileNo],
		[LastName],
		[BenefitType],
		[BenefitOption],
		[BenefitCoverage],
		[BenefitParticipation],
		[Cost],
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
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[CoCode],                                                       -- [CoCode]
				P.[FileNo],                                                       -- [FileNo]
				P.[LastName],                                                     -- [LastName]
				'VOLLIF',                                                  -- [BenefitType]
				'VOLLIF',                                                -- [BenefitOption]
				NULL,                                              -- [BenefitCoverage]
				P.[BenefitParticipation],                                         -- [BenefitParticipation]
				NULL,                                                         -- [Cost]
				'3740',                                              -- [ProductBAFFCode]
				'1',                                               -- [OptionBAFFCode]
				'0',                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				'3740',                                             -- [CampusProductsID]
				'1',                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutOrionP01PayrollADP AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[ErrorFlag] IS NULL
		AND		P.[ProductBAFFCode] IN ('37', '40')
		AND		P.[OptionBAFFCode] != '99'
		)


/************************************************************
		Populate Cost for Product 37
************************************************************/
UPDATE	DO3740
SET		[Cost]	=	DO37.[Cost]
FROM	DataOutOrionP01PayrollADP AS DO3740
		INNER JOIN DataOutOrionP01PayrollADP AS DO37	ON	DO37.[mapJobsID]	=	DO3740.[mapJobsID]
														AND	DO37.[MapperID]		=	DO3740.[MapperID]
														AND	DO37.[ProductBAFFCode] 	= 	'37'
WHERE	DO3740.[mapJobsID] = @intJobsID
AND		DO3740.[ErrorFlag] IS NULL
AND		DO3740.[ProductBAFFCode] = '3740'


/************************************************************
		Populate Cost for Product 40
************************************************************/
UPDATE	DO3740
SET		[Cost]	=	CAST(ISNULL(DO3740.[Cost], 0) AS decimal(18, 2)) + CAST(ISNULL(DO40.[Cost], 0) AS decimal(18, 2))
FROM	DataOutOrionP01PayrollADP AS DO3740
		INNER JOIN DataOutOrionP01PayrollADP AS DO40	ON	DO40.[mapJobsID]	=	DO3740.[mapJobsID]
														AND	DO40.[MapperID]		=	DO3740.[MapperID]
														AND	DO40.[ProductBAFFCode] 	= 	'40'
WHERE	DO3740.[mapJobsID] = @intJobsID
AND		DO3740.[ErrorFlag] IS NULL
AND		DO3740.[ProductBAFFCode] = '3740'


/************************************************************
		Do not send records for product 37 and 40
************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 1
FROM	DataOutOrionP01PayrollADP AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ProductBAFFCode] IN ('37', '40')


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

--	EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionP01PayrollADP', 'SocialSecurity', '-', '', 0
--	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionP01PayrollADP', 'BirthDate',					999, 	0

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
											@vcAdditionalClause	= 
												'
												AND	ISNULL(A.[ProductBAFFCode], '''')	=	ISNULL(B.[ProductBAFFCode], '''')
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 1



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutOrionP01PayrollADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		*/


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		/*
		UPDATE	DO
		SET		[CoCode]	=	COrg.[],
				[FileNo]	=	P.[EmployerKey]
				[LastName] 	= 	P.[LastName]
		FROM	DataOutOrionP01PayrollADP AS DO
				INNER JOIN PersonsCampus AS P	ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
												AND	P.[MapperID] 	= 	DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Do not send term'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		*/
	END
	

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
		Apply Business Rule to all products and terms   TD #1972
*************************************************************************/

UPDATE DO
SET BenefitParticipation = 
CASE
	WHEN OPT.[OptOutFlag] = 1 THEN '~'
	ELSE 'P'
END
FROM 	DataOutOrionP01PayrollADP AS DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 	= 	DO.[mapEmployersID]
										AND	PC.[PersonsID] 				= 	DO.[PersonsID]
										AND PC.[ProductsID] 			= 	DO.[CampusProductsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
										AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
										AND	OPT.[ProductsID]			= 	PC.[ProductsID]
										AND OPT.[OptionsID] 			= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID 


-- TD 2179 -- If Terms, make BenefitParticipation = '~' and Cost = Null
UPDATE DO
SET BenefitParticipation = '~'
FROM 	DataOutOrionP01PayrollADP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 
AND		DO.[ActionFlag] IN ('TC', 'T')

UPDATE DO
SET Cost = NULL
FROM 	DataOutOrionP01PayrollADP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 
AND		DO.BenefitParticipation = '~'


/*************************************************************************
		Deletion record will only be sent when employee opts out of coverage, 
		but still remains active in Campus.
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutOrionP01PayrollADP AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	= 	DO.[mapJobsID]
									AND	P.[MapperID]	=	DO.[MapperID]
									AND	(
											P.[TerminationDate]	IS	NOT NULL	OR
											P.[DeathDate]		IS	NOT NULL	OR
											P.[RetirementDate]	IS	NOT NULL
										)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
	
--#2179
/************************************************************
		Do not send records for product 37 and 40
************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 1
FROM	DataOutOrionP01PayrollADP AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ProductBAFFCode] IN ('37', '40')


--#2179
/************************************************************
		If Already termed in archive, do not resend
************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 6
FROM	DataOutOrionP01PayrollADP AS DO
		INNER JOIN ArchiveDataOutOrionP01PayrollADP AS ADO	ON	DO.[mapJobsID]	=	ADO.[mapJobsID]
														AND	DO.[MapperID]		=	ADO.[MapperID]
														AND	DO.[ProductBAFFCode] 	= 	ADO.[ProductBAFFCode] 
														AND DO.[OptionBAFFCode]	=	ADO.[OptionBAFFCode]
														AND ADO.[ActionFlag]	= 'T'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
