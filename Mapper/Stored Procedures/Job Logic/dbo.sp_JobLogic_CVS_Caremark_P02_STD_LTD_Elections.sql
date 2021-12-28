CREATE PROCEDURE [STAGE].[sp_JobLogic_CVS_Caremark_P02_STD_LTD_Elections]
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

Authors	:	Anthony Bowman		06/08/2009	TD #3499

			Gopala				09/24/2009	TD #3604
								Modified Error 97 to error out all eeElectionTypeID = 18 (AdditionalInformation) except for ActionFlag = 'N'
								This is due to the fact that we will now pull all records including 
								eeElectionTypeID = 18 for track change purposes.
								
			Gopala				11/11/2009	TD #3661
								Added logic to update FT_PT_Flag flag after track changes
								
			Gopala				01/05/2010	TD #3706
								Added exclusion logic for retired and death
								
			Gopala				01/15/2010	TD #3706
								Added logic to error out people who changed to parttime status and 
								class (2, 5, 11, 29, 30, 31, 77, 79) 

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
SET		@intJobsID 			= 1311
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_CVS_Caremark_P02_STD_LTD_Elections]	@intEmployersID, 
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
	SET		@intJobsID 			= 1311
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
		Additional Mapping - Opt Out - Product 70 Option 2 to Option 99
*************************************************************************/
/*
SET @varLogMsg = 'Product 70 Option 2 changing to 99'

UPDATE	DO
SET		Coverage_End_Date = null
FROM	DataOutCVSCaremarkP02	DO
		INNER JOIN ArchiveDataOutCVSCaremarkP02 ADO
			on DO.PersonsID = ADO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID 
		AND DO.OptionBAFFCode = '99' 
		AND ADO.OptionBAFFCode = '2' 
		AND DO.ProductBAFFCode = '70'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

*/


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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'SSN', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'Coverage_Effective_Date',	101,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'Coverage_End_Date',	101,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'FT_Date',	101,	0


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
											@vcAdditionalClause	= ' 
													AND B.[ProductBAFFCode] = A.[ProductBAFFCode] 
												',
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
									@varTableName			= 'DataOutCVSCaremarkP02',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Coverage_End_Date',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '70',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCVSCaremarkP02',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Coverage_End_Date',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

		
									
									
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
/*
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back as termed'	
		
		UPDATE	DO
		SET		[Last_Name] 	= 	P.[LastName],
				[First_Name] 	= 	P.[FirstName],
				[SSN]			=	P.[SSN]
		FROM	DataOutCVSCaremarkP02 DO
				INNER JOIN Persons50 P
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

*/								

			


		/**********************************************************************************************	
				Format Data Added back from Archive
		**********************************************************************************************/				
/*
		EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'SSN', '-', '', 0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'Coverage_Effective_Date',	101,	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'Coverage_End_Date',	101,	0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP02', 'FT_Date',	101,	0

*/		
	
		/**********************************************************************************************	
				Mark Full Time / Part Time Flag -- TD #3661
		**********************************************************************************************/				
		
		SET @varLogMsg = 'Update Full time / Part time flag'	
		
		UPDATE	DO
		SET		FT_PT_Flag = 				
				CASE 
					WHEN P.eeClassID IN (2,29,30,31) THEN '2'
					ELSE '1'
				END
		FROM	DataOutCVSCaremarkP02 DO
				INNER JOIN Persons50 P
					ON 	DO.[mapJobsID] = P.[mapJobsID]
					AND	DO.[PersonsID] = P.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IN ('T', 'C')

		-- Do not send people in Part Time Status TD #3706
		UPDATE	DO
		SET		ErrorFlag = '95'
		FROM	DataOutCVSCaremarkP02 DO
				INNER JOIN Persons50 P
					ON 	DO.[mapJobsID] = P.[mapJobsID]
					AND	DO.[PersonsID] = P.[PersonsID]
					AND	P.eeClassID IN (2, 5, 11, 29, 30, 31, 77, 79)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IN ('T', 'C')

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		/**********************************************************************************************	
				Do not send terms #3706 Or retired or dead
		**********************************************************************************************/

		SET @varLogMsg = 'Dont send termed records'	
		
		UPDATE	DO
		SET		ErrorFlag = '99'
		FROM	DataOutCVSCaremarkP02 DO
				INNER JOIN Persons50 P
					ON 	DO.[mapJobsID] = P.[mapJobsID]
					AND	DO.[PersonsID] = P.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		P.[eePersonStatusID] NOT IN ('4', '14')

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		/**********************************************************************************************	
				Do not send terms more that once
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back as termed'	
		
		UPDATE	DO
		SET		ErrorFlag = '98'
		FROM	DataOutCVSCaremarkP02 DO
				INNER JOIN ArchiveDataOutCVSCaremarkP02 ADO
					ON 	DO.[mapJobsID] = ADO.[mapJobsID]
					AND	DO.[PersonsID] = ADO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		ADO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		/**********************************************************************************************	
				Do not send if Added back as terms but were not opt outs
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send if Added back as terms but were not opt outs'	
		
		UPDATE	DO
		SET		ErrorFlag = '96'
		FROM	DataOutCVSCaremarkP02 DO
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 	= 	DO.[mapEmployersID]
						AND	PC.[PersonsID] 				= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
						AND PROD.[EmployerKey] 			=	DO.[ProductBAFFCode]
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND	OPT.[ProductsID]			= 	PC.[ProductsID]
						AND OPT.[OptionsID] 			= 	PC.[OptionsID]
						AND OPT.[OptOutFlag]			= 	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		/**********************************************************************************************	
				Do not send terms for eeElectionTypeID = 18
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back as termed'	
		
		UPDATE	DO
		SET		ErrorFlag = '97'
		FROM	DataOutCVSCaremarkP02 DO
		WHERE	DO.[mapJobsID] = @intJobsID
-- TD #3604
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[AdditionalInformation] = 18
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