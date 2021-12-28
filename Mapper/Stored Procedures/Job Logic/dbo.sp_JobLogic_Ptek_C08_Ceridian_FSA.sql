CREATE PROCEDURE [Stage].[sp_JobLogic_Ptek_C08_Ceridian_FSA]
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
Purpose :	This Proc will run Job specific logic for the Proprietary
			data feed from Ptek to Ceridian FSA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui					07/21/2003

History:	Thuy Bui					04/20/2006	Default EmployeeCost to NULL

			Thuy Bui					04/25/2006	File Date s/b mmddyy
			
			Richard W Collins			08/01/2006	Converted to DP.NET
													
			Thuy Bui					11/08/2006	TD #1830
													Update file layout to truncate phone numbers to 10 digits
													
			Richard W Collins			01/22/2006	TD #2088, and ITG #46912
													Updated for 2007 options
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 1
SET		@intJobsID 			= 878
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Ptek_C08_Ceridian_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 1
	SET		@intJobsID 			= 878
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Ptek_C08_Ceridian_FSA'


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
UPDATE	DO
SET		[AdditionalInformation] = 
			(
				SELECT	MAX(PROD.[ProductPlanStartDate])
				FROM	PersonCoverage50 AS PC		
						INNER JOIN camProducts AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
														AND	PROD.[EmployerKey] 	IN	('19', '20')
				WHERE	PC.[mapJobsID] 	= 	DO.[mapJobsID]
				AND		PC.[PersonsID] 	= 	DO.[PersonsID]			
			)
FROM 	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 


UPDATE	DO
SET		[OriginalEffectiveDate] = [dbo].[mapMaxDate](
														CAST(DO.[HireDate] AS datetime),
														CAST(DO.[AdditionalInformation] AS datetime)
													)
FROM 	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 


UPDATE	DO
SET		[Password] = REVERSE(RIGHT(DO.[EmployeeSSN], 4))
FROM 	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 


/*
UPDATE	DO
SET		[OfferingClientMap] = 	OPT.[EmployerKey]
FROM 	DataOutPtekC08FSACeridianEEL AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'1'
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND	OPT.[EmployerKey] 	IN	('17', '18', '19', '20')
WHERE	DO.[mapJobsID] = @intJobsID 
*/


/************************************************************
		Insert the Data into DataOutPtekC08FSACeridianEMP
		for people selected either Medical or Dental
************************************************************/
INSERT	INTO DataOutPtekC08FSACeridianEEL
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
		[RecordType],
		[ClientID],
		[ClientCode],
		[DataDestination],
		[EmployeeSSN],
		[BenefitTypeClientMap],
		[OfferingClientMap],
		[OfferingLevelClientMap],
		[Increment],
		[PayDate],
		[DataType],
		[EmployeeVolume],
		[EmployeeCost],
		[EmployerVolume],
		[EmployerCost],
		[OriginalEffectiveDate],
		[ChangeEffectiveDate],
		[CreateDepElections],
		[TerminationDate],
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
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'EEL',                                                   -- [RecordType]
				'97823',                                                     -- [ClientID]
				'PTK',                                                   -- [ClientCode]
				'0',                                              -- [DataDestination]
				P.[SSN],                                                  -- [EmployeeSSN]
				PROD.[EmployerKey],                                         -- [BenefitTypeClientMap]
				OPT.[EmployerKey],                                            -- [OfferingClientMap]
				PROD.[EmployerKey],                                       -- [OfferingLevelClientMap]
				'0',                                                    -- [Increment]
				PROD.[ProductPlanStartDate],                                                      -- [PayDate]
				'EM',                                                     -- [DataType]
				NULL,                                               -- [EmployeeVolume]
				NULL,                                                 -- [EmployeeCost]
				NULL,                                               -- [EmployerVolume]
				'0',                                                 -- [EmployerCost]
				PC.[CoverageBeginDate],                                        -- [OriginalEffectiveDate]
				PC.[CoverageChangeDate],                                          -- [ChangeEffectiveDate]
				'F',                                           -- [CreateDepElections]
				PC.[CoverageEndDate],                                              -- [TerminationDate]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutPtekC08FSACeridianEEL AS DO
				INNER JOIN Persons50 AS P				ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[PersonsID] 				= 	DO.[PersonsID]
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID]			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey] 			IN	('17', '19', '20', '22', '23')
		WHERE	DO.[mapJobsID] = @intJobsID 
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
		ChangeEffectiveDate
*************************************************************************/
UPDATE	DOEMP
SET		[ChangeEffectiveDate] = DOEEL.[ChangeEffectiveDate]
FROM	DataOutPtekC08FSACeridianEMP AS DOEMP
		INNER JOIN DataOutPtekC08FSACeridianEEL AS DOEEL	ON	DOEEL.[mapJobsID]	=	DOEMP.[mapJobsID]
															AND	DOEEL.[MapperID]	=	DOEMP.[MapperID]
WHERE	DOEMP.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'EmployeeSSN'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'LoginID'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'EmployeeSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'HireDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'TerminationDate',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'OriginalEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'ChangeEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'Birthdate',				101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'PayDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'OriginalEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'ChangeEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'TerminationDate',			101

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'HomePhone',  
									@varFindStr 		=	'(',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'HomePhone',  
									@varFindStr 		=	'-',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'BusinessPhone',  
									@varFindStr 		=	'(',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'BusinessPhone',  
									@varFindStr 		=	'-',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  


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
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC08FSACeridianEEL',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC08FSACeridianEEL',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC08FSACeridianEEL',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
	

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/**********************************************************************************************	
		Do not send term
**********************************************************************************************/
EXEC sp_br_DoNotSendTerm	@intJobsID,
							@vcTableName	= 'DataOutPtekC08FSACeridianEMP',
							@vcColumnName	= 'TerminationDate',
							@intTimeOrDays	= 30


EXEC sp_br_DoNotSendTerm	@intJobsID,
							@vcTableName	= 'DataOutPtekC08FSACeridianEEL',
							@vcColumnName	= 'TerminationDate',
							@intTimeOrDays	= 30							


UPDATE	DOEEL
SET		[ErrorFlag] = DOEMP.[ErrorFlag]
FROM	DataOutPtekC08FSACeridianEMP AS DOEMP
		INNER JOIN DataOutPtekC08FSACeridianEEL AS DOEEL
			ON	DOEEL.[mapJobsID]	=	DOEMP.[mapJobsID]
			AND	DOEEL.[MapperID]	=	DOEMP.[MapperID]
			AND	DOEEL.[ErrorFlag]	IS	NULL
WHERE	DOEMP.[mapJobsID] = @intJobsID
AND		DOEMP.[ErrorFlag] IS NOT NULL


UPDATE	DOEMP
SET		[ErrorFlag] = DOEMP.[ErrorFlag]
FROM	DataOutPtekC08FSACeridianEEL AS DOEEL
		INNER JOIN DataOutPtekC08FSACeridianEMP AS DOEMP
			ON	DOEMP.[mapJobsID]	=	DOEEL.[mapJobsID]
			AND	DOEMP.[MapperID]	=	DOEEL.[MapperID]
			AND	DOEMP.[ErrorFlag]	IS	NULL
WHERE	DOEEL.[mapJobsID] = @intJobsID
AND		DOEEL.[ErrorFlag] IS NOT NULL


UPDATE	DO
SET		[HomePhone] = LEFT(DO.[HomePhone], 10)
FROM	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(ISNULL(DO.[HomePhone], '')) > 10


UPDATE	DO
SET		[BusinessPhone] = LEFT(DO.[BusinessPhone], 10)
FROM	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(ISNULL(DO.[BusinessPhone], '')) > 10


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