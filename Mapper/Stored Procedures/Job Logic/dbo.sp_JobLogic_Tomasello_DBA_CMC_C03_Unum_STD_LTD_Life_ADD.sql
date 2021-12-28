CREATE PROCEDURE [Stage].[sp_JobLogic_Tomasello_DBA_CMC_C03_Unum_STD_LTD_Life_ADD]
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/18/2006		Created 	TD # (BAEDI) and ITG #39198

History:	Richard W Collins		07/24/2006		Modified	TD #922 (BAEDI) 
			Removed call to ZeroPad, fixed potential bug in term add back with eEnroll2 count
				

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 85
SET		@intJobsID 			= 854
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Tomasello_DBA_CMC_C03_Unum_STD_LTD_Life_ADD]	@intEmployersID, 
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

	SET 	@intEmployersID		= 85
	SET		@intJobsID 			= 854
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Tomasello_DBA_CMC_C03_Unum_STD_LTD_Life_ADD'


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



/***********************************************************
	Save Coverage Begin Date for Product 5 STD 
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 5 STD'

UPDATE	DO	
SET		[Product5CoverageBeginDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCMCC03UnumSTDLTDLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('5')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/***********************************************************
	Save Coverage Begin Date for Product 6 LTD
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 6 LTD'

UPDATE	DO	
SET		[Product6CoverageBeginDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCMCC03UnumSTDLTDLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('6')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/***********************************************************
	Save Coverage Begin Date for Product 13 Basic Life and AD&D
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 13 Basic Life and AD&D'

UPDATE	DO	
SET		[Product13CoverageBeginDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCMCC03UnumSTDLTDLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('13')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
	Effective Date Logic
		Class = 1100
***********************************************************/
SET @varLogMsg = 'Effective Date Logic Class = 1100'

UPDATE		DO
SET			[EffectiveDate] =	dbo.mapMaxDate(PC5.[CoverageChangeDate],PC13.[CoverageChangeDate])
FROM		DataOutCMCC03UnumSTDLTDLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC5
											ON 		PC5.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC5.[EmployersID] 		=	P.[EmployersID]
											AND 	PC5.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD5
											ON  	PROD5.[EmployersID]		= 	PC5.[EmployersID]
											AND 	PROD5.[ProductsID] 		= 	PC5.[ProductsID]
											AND		PROD5.[EmployerKey]		=	'5'
				INNER JOIN camOptions AS OPT5
											ON  	OPT5.[EmployersID] 		= 	PC5.[EmployersID]
											AND 	OPT5.[ProductsID] 		= 	PC5.[ProductsID]
											AND 	OPT5.[OptionsID] 		= 	PC5.[OptionsID]
											AND		OPT5.[EmployerKey]		=	'1'
				INNER JOIN PersonCoverage50 AS PC13
											ON 		PC13.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC13.[EmployersID]	 	=	P.[EmployersID]
											AND 	PC13.[PersonsID] 		= 	P.[PersonsID]							
				INNER JOIN camProducts AS PROD13
											ON  	PROD13.[EmployersID]	= 	PC13.[EmployersID]
											AND 	PROD13.[ProductsID] 	= 	PC13.[ProductsID]
											AND		PROD13.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT13
											ON  	OPT13.[EmployersID] 	= 	PC13.[EmployersID]
											AND 	OPT13.[ProductsID] 		= 	PC13.[ProductsID]
											AND 	OPT13.[OptionsID] 		= 	PC13.[OptionsID]
											AND		OPT13.[EmployerKey]		=	'1'
WHERE		DO.[mapJobsID] 	= 	@intJobsID
AND			DO.[Class] 		=	'1100'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/***********************************************************
	Effective Date Logic
		Class = 1101
***********************************************************/
SET @varLogMsg = 'Effective Date Logic Class = 1101'

UPDATE		DO
SET			[EffectiveDate] =	dbo.mapMax3Date(PC5.[CoverageChangeDate],PC6.[CoverageChangeDate],PC13.[CoverageChangeDate])
FROM		DataOutCMCC03UnumSTDLTDLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC5
											ON 		PC5.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC5.[EmployersID] 		=	P.[EmployersID]
											AND 	PC5.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD5
											ON  	PROD5.[EmployersID]		= 	PC5.[EmployersID]
											AND 	PROD5.[ProductsID] 		= 	PC5.[ProductsID]
											AND		PROD5.[EmployerKey]		=	'5'
				INNER JOIN camOptions AS OPT5
											ON  	OPT5.[EmployersID] 		= 	PC5.[EmployersID]
											AND 	OPT5.[ProductsID] 		= 	PC5.[ProductsID]
											AND 	OPT5.[OptionsID] 		= 	PC5.[OptionsID]
											AND		OPT5.[EmployerKey]		=	'1'
				INNER JOIN PersonCoverage50 AS PC6
											ON 		PC6.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC6.[EmployersID] 		=	P.[EmployersID]
											AND 	PC6.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD6
											ON  	PROD6.[EmployersID]		= 	PC6.[EmployersID]
											AND 	PROD6.[ProductsID] 		= 	PC6.[ProductsID]
											AND		PROD6.[EmployerKey]		=	'6'
				INNER JOIN camOptions AS OPT6
											ON  	OPT6.[EmployersID] 		= 	PC6.[EmployersID]
											AND 	OPT6.[ProductsID] 		= 	PC6.[ProductsID]
											AND 	OPT6.[OptionsID] 		= 	PC6.[OptionsID]
											AND		OPT6.[EmployerKey]		=	'1'

				INNER JOIN PersonCoverage50 AS PC13
											ON 		PC13.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC13.[EmployersID]	 	=	P.[EmployersID]
											AND 	PC13.[PersonsID] 		= 	P.[PersonsID]							
				INNER JOIN camProducts AS PROD13
											ON  	PROD13.[EmployersID]	= 	PC13.[EmployersID]
											AND 	PROD13.[ProductsID] 	= 	PC13.[ProductsID]
											AND		PROD13.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT13
											ON  	OPT13.[EmployersID] 	= 	PC13.[EmployersID]
											AND 	OPT13.[ProductsID] 		= 	PC13.[ProductsID]
											AND 	OPT13.[OptionsID] 		= 	PC13.[OptionsID]
											AND		OPT13.[EmployerKey]		=	'1'
WHERE		DO.[mapJobsID] 	= 	@intJobsID
AND			DO.[Class] 		=	'1101'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/***********************************************************
	Add Type - Fill in with 'O' if this is a rehire
	Rehire is defined as having a termination record previous 
	file which has a termination date of less than 30 days from 
	the current date.
***********************************************************/
SET @varLogMsg = 'Update Add Type'

UPDATE		DO
SET			[AddType] =	'O'
FROM		DataOutCMCC03UnumSTDLTDLife DO
				INNER JOIN	ArchiveDataOutCMCC03UnumSTDLTDLife AS ADO	
											ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
											AND		ADO.[MapperID]		=		DO.[MapperID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ADO.[TermDate] IS NOT NULL
AND			Cast(ADO.[TermDate] as datetime) > DateAdd(d,-30,getdate())		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOH',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOB',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'EffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'TermDate',	101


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

		/*********************************************
			For Employee Termination update TermDate with Persons TerminationDate
		*********************************************/	
		SET @varLogMsg = 'For Employee Termination update TermDate with Persons TerminationDate'
		
		UPDATE		DO
		SET			[TermDate]	=	P.[TerminationDate]
		FROM		DataOutCMCC03UnumSTDLTDLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 13, 16)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/***********************************************************
			Save Coverage End Date for Product 5 STD Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 5 STD Termed records'
		
		UPDATE	DO	
		SET		[Product5TermDate]		=	PC.[CoverageEndDate]
		FROM	DataOutCMCC03UnumSTDLTDLife	DO
				INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	in	('5')
				INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	in	('1')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/***********************************************************
			Save Coverage End Date for Product 6 LTD Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 6 LTD Termed records'
		
		UPDATE	DO	
		SET		[Product6TermDate]				=	PC.[CoverageEndDate]
		FROM	DataOutCMCC03UnumSTDLTDLife	DO
				INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	in	('6')
				INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	in	('1')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/***********************************************************
			Save Coverage End Date for Product 13 Basic Life and AD&D Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 13 Basic Life and AD&D Termed records'
		
		UPDATE	DO	
		SET		[Product13TermDate]					=	PC.[CoverageEndDate]
		FROM	DataOutCMCC03UnumSTDLTDLife	DO
				INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	in	('13')
				INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	in	('1')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/
		SET @varLogMsg = 'Mark Product Specific Action Flags'
		
		-- Product 5  STD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag5',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 5,					-- CompareChanges 
													@intFileFormatsID		= 634,					-- mapFileFormatsID 
													@intTablesID			= 623,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 6  LTD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag6',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 6,					-- CompareChanges 
													@intFileFormatsID		= 634,					-- mapFileFormatsID 
													@intTablesID			= 623,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 13  LTD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag13',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 13,					-- CompareChanges 
													@intFileFormatsID		= 634,					-- mapFileFormatsID 
													@intTablesID			= 623,					-- mapTablesID	
													@intAddBackTerm			= 1							
													
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		SET @varLogMsg = 'Set Coverage End Date for termed records'
		
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC03UnumSTDLTDLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product5TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '5',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag5',
									@intNeverUseEmployerKey = 1	

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC03UnumSTDLTDLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product6TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag6',
									@intNeverUseEmployerKey = 1			

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC03UnumSTDLTDLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product13TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '13',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag13',
									@intNeverUseEmployerKey = 1


			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data and class
		**********************************************************************************************/
		SET @varLogMsg = 'Update Records added back from Archive to have most recent Demographic Data'
		
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary2Value]
		FROM		DataOutCMCC03UnumSTDLTDLife	DO
					INNER JOIN Persons50 AS P				
															ON	P.[mapJobsID]		=	DO.[mapJobsID]
															AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
															ON	PSV.[mapJobsID]		=	P.[mapJobsID]
															AND	PSV.[EmployersID]	=	P.[EmployersID]
															AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			

		/***********************************************************
			Populate the TermDate if all active coverages are termed
		***********************************************************/
		SET @varLogMsg = 'Populate the TermDate if all active coverages are termed'
		
		DECLARE @varEffectiveDateFieldNames as varchar(2000)
		DECLARE @varCoverageEndDateFieldNames as varchar(2000)

		SET		@varEffectiveDateFieldNames 	= 'Product5CoverageBeginDate,Product6CoverageBeginDate,Product13CoverageBeginDate'
		SET		@varCoverageEndDateFieldNames 	= 'Product5TermDate,Product6TermDate,Product13TermDate'

		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutCMCC03UnumSTDLTDLife',			-- DataOut Table Name
															'TermDate',								-- Term Date Field Name
															3,										-- # of Products
															@varEffectiveDateFieldNames,			-- String array of each Field name which indicates active coverage (i.e is not null)
															@varCoverageEndDateFieldNames			-- String array of each field name of the coverage end date
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
					Employee Terminated from Employment (PersonsStatus = 1, 13 or 16)
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - TE'
		
		-- Case #1, Employee Terminated from Employment (PersonsStatus = 1) or Death (PersonStatus = 2)
		UPDATE		DO
		SET			[TermReason]	=	'TE'
		FROM		DataOutCMCC03UnumSTDLTDLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 13, 16)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
						Update Term Reason for records added back from archive
						due to class change to from an eligible to ineligible class
						Additional Information will hold the original unmapped ClassID
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - CT'
		
		UPDATE		DO
		SET			[TermReason]	=	'CT'
		FROM		DataOutCMCC03UnumSTDLTDLife DO
					INNER JOIN	ArchiveDataOutCMCC03UnumSTDLTDLife AS ADO	
												ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
												AND		ADO.[MapperID]	=	DO.[MapperID]
												AND		ADO.[AdditionalInformation]	in ('1','4','8','29') 	--Eligible Classes 
					INNER JOIN Persons50 AS P				
												ON		P.[mapJobsID]	=	DO.[mapJobsID]
												AND		P.[PersonsID]	=	DO.[PersonsID]							
												AND		P.[eeClassID] in (30,31)		-- Ineligible Class
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/***********************************************************
			Add Type - Fill in with 'O' if this is a rehire
			Rehire is defined as having a termination record previous 
			file which has a termination date of less than 30 days from 
			the hire date.
		***********************************************************/
		SET @varLogMsg = 'AddType = O'
		
		UPDATE		DO
		SET			[AddType] =	'O'
		FROM		DataOutCMCC03UnumSTDLTDLife DO
						INNER JOIN	ArchiveDataOutCMCC03UnumSTDLTDLife AS ADO	
													ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
													AND		ADO.[MapperID]		=		DO.[MapperID]
						INNER JOIN	Persons50 P 	
													ON		P.[mapJobsID]		=		DO.[mapJobsID]
													AND		P.[PersonsID]		=		DO.[PersonsID]					
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			ADO.[TermDate] IS NOT NULL
		AND			Cast(ADO.[TermDate] as datetime) > DateAdd(d,-30,P.[HireDate])		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOH',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'DOB',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC03UnumSTDLTDLife', 'TermDate',	101

		/**********************************************************************************************	
		--				Do not send "New" terms
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send New Terms'
		
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutCMCC03UnumSTDLTDLife DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once'
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutCMCC03UnumSTDLTDLife',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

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
HEADER / TRAILER
*************************************************************************/

/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/
SET @varLogMsg = 'Clear eEnroll2 field'

UPDATE	DO
SET		[eEnroll2] = NULL
FROM 	DataOutCMCC03UnumSTDLTDLife DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutCMCC03UnumSTDLTDLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutCMCC03UnumSTDLTDLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
SET @varLogMsg = 'Update eEnroll2 field for 1st record only'


UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutCMCC03UnumSTDLTDLife DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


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