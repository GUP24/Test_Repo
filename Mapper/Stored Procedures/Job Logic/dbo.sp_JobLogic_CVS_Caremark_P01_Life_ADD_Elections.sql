CREATE PROCEDURE [STAGE].[sp_JobLogic_CVS_Caremark_P01_Life_ADD_Elections]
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
Purpose :	This Proc will run Job specific logic for the Proprietary data 
			feed from Campus to CVS-Caremark

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		03/30/2009	TD #3439

History:	Richard W Collins		07/20/2009	TD #3534
			Added logic for Smoker field per client request
			
			Bobby Viall				10/20/2009	TD #3648
			Changed EffectiveDates from CoverageChangeDate to CoverageBeginDate 
			in the Additional Mapping section to match the ISD

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 131
SET		@intJobsID 			= 1302
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_CVS_Caremark_P01_Life_ADD_Elections]	@intEmployersID, 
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

	SET 	@intEmployersID		= 131
	SET		@intJobsID 			= 1302
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_CVS_Caremark_P01_Life_ADD_Elections'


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
		Additional Mapping - Supplemental Life - Product 14
*************************************************************************/

SET @varLogMsg = 'Supplemental Life - Product 14'

UPDATE	DO
SET		SupplVolume 	= 	PC.[Volume],
		SupplEffDt		=	PC.[CoverageBeginDate],
		SupplSalMult	=	OPT.[EmployerKey],
		--TD #3534 Smoker field new logic
		Smoker 			=	CASE 
								WHEN PC.[eeCoverageLevelsID] = 10 THEN 'Y' 
								WHEN PC.[eeCoverageLevelsID] = 11 THEN 'N' 
								ELSE NULL
							END
FROM	DataOutCVSCaremarkP01	DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
			AND PROD.[EmployerKey] = '14'
		INNER JOIN camOptions OPT
			ON 	OPT.[OptionsID]	= PC.[OptionsID]
			AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


SET @varLogMsg = 'Supplemental Spouse Life - Product 16'

UPDATE	DO
SET		SupSpVolume 	= 	PC.[Volume],
		SupSpEffDt		=	PC.[CoverageBeginDate],
		--TD #3534 SpSmoker field new logic
		SpSmoker		=	CASE 
								WHEN OPT.[EmployerKey] = '1' THEN 'N' 
								WHEN OPT.[EmployerKey] = '2' THEN 'Y' 
								ELSE NULL
							END
FROM	DataOutCVSCaremarkP01	DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
			AND PROD.[EmployerKey] = '16'
		INNER JOIN camOptions OPT
			ON 	OPT.[OptionsID]	= PC.[OptionsID]
			AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


SET @varLogMsg = 'Dependent Fields'

UPDATE	DO
SET		SpSSN			=	D.[SSN],
		SpLastName		=	D.[LastName],
		SpFirstName		=	D.[FirstName],
		SpMidInitial	=	LEFT(D.[MiddleName],1),
		SpDOB			=	D.[DateOfBirth]
FROM	DataOutCVSCaremarkP01	DO
		INNER JOIN Dependents50 D
			ON	D.[PersonsID] = DO.[PersonsID]
			AND D.[eeDependentRelationID] = 2
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SupSpEffDt] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Supplemental Child Life - Product 18'

UPDATE	DO
SET		SupChVolume 	= 	PC.[Volume],
		SupChEffDt		=	PC.[CoverageBeginDate]
FROM	DataOutCVSCaremarkP01	DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
			AND PROD.[EmployerKey] = '18'
		INNER JOIN camOptions OPT
			ON 	OPT.[OptionsID]	= PC.[OptionsID]
			AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


SET @varLogMsg = 'Optional AD&D - Product 8'

UPDATE	DO
SET		ADDVolume 		= 	PC.[Volume],
		ADDEffDt		=	PC.[CoverageBeginDate],
		ADDSalMult		=	OPT.[EmployerKey]
FROM	DataOutCVSCaremarkP01	DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
			AND PROD.[EmployerKey] = '8'
		INNER JOIN camOptions OPT
			ON 	OPT.[OptionsID]	= PC.[OptionsID]
			AND OPT.[OptOutFlag] = 0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SpSSN', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'DOB',	101,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupplEffDt',	101,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SpDOB',	101,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupSpEffDt',	101,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupChEffDt',	101,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'ADDEffDt',	101,	0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupplVolume', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupSpVolume', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupChVolume', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'ADDVolume', '.', '', 0

UPDATE DO
SET 
	SpDOB  		= CASE WHEN SpDOB  IS NULL THEN '00/00/0000' ELSE DO.SpDOB  END,
	SupplEffDt 	= CASE WHEN SupplEffDt IS NULL THEN '00/00/0000' ELSE DO.SupplEffDt END,
	SupplEndDt 	= CASE WHEN SupplEndDt IS NULL THEN '00/00/0000' ELSE DO.SupplEndDt END,
	SupSpEffDt 	= CASE WHEN SupSpEffDt IS NULL THEN '00/00/0000' ELSE DO.SupSpEffDt END,
	SupSpEndDt 	= CASE WHEN SupSpEndDt IS NULL THEN '00/00/0000' ELSE DO.SupSpEndDt END,
	SupChEffDt 	= CASE WHEN SupChEffDt IS NULL THEN '00/00/0000' ELSE DO.SupChEffDt END,
	SupChEndDt 	= CASE WHEN SupChEndDt IS NULL THEN '00/00/0000' ELSE DO.SupChEndDt END,
	ADDEffDt 	= CASE WHEN ADDEffDt IS NULL THEN '00/00/0000' ELSE DO.ADDEffDt END,
	ADDEndDt 	= CASE WHEN ADDEndDt IS NULL THEN '00/00/0000' ELSE DO.ADDEndDt END
	FROM DataOutCVSCaremarkP01 DO
WHERE	DO.[mapJobsID] = @intJobsID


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
									@varTableName			= 'DataOutCVSCaremarkP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SupplEndDt',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,  
									@TermOnly				= 0,  
									@intNeverUseEmployerKey = 1
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCVSCaremarkP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SupSpEndDt',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,  
									@TermOnly				= 0,  
									@intNeverUseEmployerKey = 1

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCVSCaremarkP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SupChEndDt',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,  
									@TermOnly				= 0,  
									@intNeverUseEmployerKey = 1
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCVSCaremarkP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'ADDEndDt',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '8',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,  
									@TermOnly				= 0,  
									@intNeverUseEmployerKey = 1
									
									
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back as termed'	
		
		UPDATE	DO
		SET		[LastName] 		= 	P.[LastName],
				[FirstName] 	= 	P.[FirstName],
				[MiddleInit] 	= 	P.[MiddleName],
				[SSN]			=	P.[SSN],
				[DOB]			=	P.[DateOfBirth]
		FROM	DataOutCVSCaremarkP01 DO
				INNER JOIN Persons50 P
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID]	= @intJobsID
			AND	DO.[ActionFlag]	IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

									
		/**********************************************************************************************	
				Update Opt-Out records
		**********************************************************************************************/
		SET @varLogMsg = 'Update Opt-Out records - Supp Life'	
		
		UPDATE	DO
		SET		[SupplEffDt]				=	ADO.[SupplEffDt],
				[SupplEndDt]				=	DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM	DataOutCVSCaremarkP01 DO
				INNER JOIN ArchiveDataOutCVSCaremarkP01 ADO
					ON	ADO.PersonsID		= DO.PersonsID
				INNER JOIN PersonCoverage50 PC
					ON	PC.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND PROD.[EmployerKey] 	= '14'
				INNER JOIN camOptions OPT
					ON 	OPT.[OptionsID]		= PC.[OptionsID]
					AND OPT.[OptOutFlag] 	= 1
		WHERE	DO.[mapJobsID] 				= @intJobsID
		AND		ADO.[SupplEffDt]	IS NOT NULL
		AND		ADO.[SupplEffDt]	<> '00/00/0000'
		AND		DO.[ActionFlag]		= 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				



		SET @varLogMsg = 'Update Opt-Out records - Supp Spouse Life'	
		
		UPDATE	DO
		SET		[SupSpEffDt]				=	ADO.[SupSpEffDt],
				[SupSpEndDt]				=	DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM	DataOutCVSCaremarkP01 DO
				INNER JOIN ArchiveDataOutCVSCaremarkP01 ADO
					ON	ADO.PersonsID		= DO.PersonsID
				INNER JOIN PersonCoverage50 PC
					ON	PC.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND PROD.[EmployerKey] 	= '16'
				INNER JOIN camOptions OPT
					ON 	OPT.[OptionsID]		= PC.[OptionsID]
					AND OPT.[OptOutFlag] 	= 1
		WHERE	DO.[mapJobsID] 				= @intJobsID
		AND		ADO.[SupSpEffDt]	IS NOT NULL
		AND		ADO.[SupSpEffDt]	<> '00/00/0000'
		AND		DO.[ActionFlag]		= 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				



		SET @varLogMsg = 'Update Opt-Out records - Supp Child Life'	
		
		UPDATE	DO
		SET		[SupChEffDt]				=	ADO.[SupChEffDt],
				[SupChEndDt]				=	DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM	DataOutCVSCaremarkP01 DO
				INNER JOIN ArchiveDataOutCVSCaremarkP01 ADO
					ON	ADO.PersonsID		= DO.PersonsID
				INNER JOIN PersonCoverage50 PC
					ON	PC.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND PROD.[EmployerKey] 	= '18'
				INNER JOIN camOptions OPT
					ON 	OPT.[OptionsID]		= PC.[OptionsID]
					AND OPT.[OptOutFlag] 	= 1
		WHERE	DO.[mapJobsID] 				= @intJobsID
		AND		ADO.[SupChEffDt]	IS NOT NULL
		AND		ADO.[SupChEffDt]	<> '00/00/0000'
		AND		DO.[ActionFlag]		= 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		SET @varLogMsg = 'Update Opt-Out records - AD&D'	
		
		UPDATE	DO
		SET		[ADDEffDt]					=	ADO.[ADDEffDt],
				[ADDEndDt]					=	DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM	DataOutCVSCaremarkP01 DO
				INNER JOIN ArchiveDataOutCVSCaremarkP01 ADO
					ON	ADO.PersonsID		= DO.PersonsID
				INNER JOIN PersonCoverage50 PC
					ON	PC.[PersonsID] 		= DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND PROD.[EmployerKey] 	= '8'
				INNER JOIN camOptions OPT
					ON 	OPT.[OptionsID]		= PC.[OptionsID]
					AND OPT.[OptOutFlag] 	= 1
		WHERE	DO.[mapJobsID] 				= @intJobsID
		AND		ADO.[ADDEffDt]		IS NOT NULL
		AND		ADO.[ADDEffDt]	<> '00/00/0000'
		AND		DO.[ActionFlag]		= 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

									
		/**********************************************************************************************	
				Update Opt-Out records - Supp Life
		**********************************************************************************************/
		SET @varLogMsg = 'Update Opt-Out records - Supp Life'	
		
		UPDATE	DO
		SET		[SupplEndDt]		= '00/00/0000'
		FROM	DataOutCVSCaremarkP01 DO
		WHERE	DO.[mapJobsID] 		= @intJobsID
		AND		DO.[SupplEffDt]		= '00/00/0000'
		AND		DO.[ActionFlag]		= 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				



		SET @varLogMsg = 'Update Opt-Out records - Supp Spouse Life'	
		
		UPDATE	DO
		SET		[SupSpEndDt]		= '00/00/0000'
		FROM	DataOutCVSCaremarkP01 DO
		WHERE	DO.[mapJobsID] 		= @intJobsID
		AND		DO.[SupSpEffDt]		= '00/00/0000'
		AND		DO.[ActionFlag]		= 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				



		SET @varLogMsg = 'Update Opt-Out records - Supp Child Life'	
		
		UPDATE	DO
		SET		[SupChEndDt]		= '00/00/0000'
		FROM	DataOutCVSCaremarkP01 DO
		WHERE	DO.[mapJobsID] 		= @intJobsID
		AND		DO.[SupChEffDt]		= '00/00/0000'
		AND		DO.[ActionFlag]		= 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		SET @varLogMsg = 'Update Opt-Out records - AD&D'	
		
		UPDATE	DO
		SET		[ADDEndDt]			= '00/00/0000'
		FROM	DataOutCVSCaremarkP01 DO
		WHERE	DO.[mapJobsID] 		= @intJobsID
		AND		DO.[ADDEffDt]		= '00/00/0000'
		AND		DO.[ActionFlag]		= 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR							


		/**********************************************************************************************	
				Format Data Added back from Archive
		**********************************************************************************************/				
		EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SSN', '-', '', 0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'DOB',	101,	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupplEndDt',	101,	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupSpEndDt',	101,	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'SupChEndDt',	101,	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP01', 'ADDEndDt',	101,	0
		
		
		
		/**********************************************************************************************	
				Do not send terms more that once
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back as termed'	
		
		UPDATE	DO
		SET		ErrorFlag = '99'
		FROM	DataOutCVSCaremarkP01 DO
				INNER JOIN ArchiveDataOutCVSCaremarkP01 ADO
					ON 	DO.[mapJobsID] = ADO.[mapJobsID]
					AND	DO.[PersonsID] = ADO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		ADO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	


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