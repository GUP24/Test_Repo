CREATE PROCEDURE stage.sp_JobLogic_Euro_C22_BRI_FSA_2007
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

Authors	:	Gopala				11/29/2007

			Gopala				12/12/2008		TD #3303
								Modified EmployerID Mapping. Removed Concatenation.
								
			Gopala				01/08/2010		TD #3714
								Added logic to include 3WHQ

History:	


Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1140
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C22_BRI_FSA_2007]	@intEmployersID, 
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

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 1140
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C22_BRI_FSA_2007'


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
		Additional Mapping (if any)
*************************************************************************/

SET @varLogMsg = 'Update Health Insurance Group Name and Date'	

UPDATE	DO
SET		EmployerHealthInsuranceGroupName = OPT.OptionName,
		EmployerHealthInsuranceEffectiveDate = dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
FROM	DataOutEuroC22BRIFSA2007 DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	=	'1'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND	OPT.[ProductsID]	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[OptOutFlag] 	= 	0									
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Blank Health Insurance Group Name and Date For EE With No Medical Option'	

UPDATE	DO
SET		EmployerHealthInsuranceGroupName = 'NoMed',
		EmployerHealthInsuranceEffectiveDate = ''
FROM	DataOutEuroC22BRIFSA2007 DO

WHERE	DO.[mapJobsID] = @intJobsID
AND 	DO.[EmployerHealthInsuranceGroupName] IS NULL


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Update Dental Insurance Group Name and Date'	

UPDATE	DO
SET		EmployerDentalInsuranceGroupName = OPT.OptionName,
		EmployerDentalInsuranceEffectiveDate = dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
FROM	DataOutEuroC22BRIFSA2007 DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	=	'2'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND	OPT.[ProductsID]	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[OptOutFlag] 	= 	0									
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Blank Dental Insurance Group Name and Date For EE With No Dental Option'	

UPDATE	DO
SET		EmployerDentalInsuranceGroupName = 'NoDen',
		EmployerDentalInsuranceEffectiveDate = ''
FROM	DataOutEuroC22BRIFSA2007 DO

WHERE	DO.[mapJobsID] = @intJobsID
AND 	DO.[EmployerDentalInsuranceGroupName] IS NULL


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Update Vision Insurance Group Name and Date'	

UPDATE	DO
SET		EmployerVisionInsuranceGroupName = OPT.OptionName,
		EmployerVisionInsuranceEffectiveDate = dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
FROM	DataOutEuroC22BRIFSA2007 DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	=	'3'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND	OPT.[ProductsID]	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[OptOutFlag] 	= 	0									
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Blank Vision Insurance Group Name and Date For EE With No Vision Option'	

UPDATE	DO
SET		EmployerVisionInsuranceGroupName = 'NoOpt',
		EmployerVisionInsuranceEffectiveDate = ''
FROM	DataOutEuroC22BRIFSA2007 DO

WHERE	DO.[mapJobsID] = @intJobsID
AND 	DO.[EmployerVisionInsuranceGroupName] IS NULL


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	Set BeniversalCardParticipant based on OrgField5 and products selected
*************************************************************************/

SET @varLogMsg = 'Set BeniversalCardParticipant based on OrgField5 and products selected'	

UPDATE	DO
SET		DO.[BeniversalCardParticipant] = 'C'
FROM	DataOutEuroC22BRIFSA2007 DO
WHERE	DO.[mapJobsID] = @intJobsID
--TD# 3303	AND	DO.[AdditionalInformation] IN ('5HAV','11AB','2WW','4CHI','4COR','4DC','4NY','4PIT','4SF','7CHI','74DC','7IMP','9RET')
		AND	DO.[AdditionalInformation] IN ('5HAV','11AB','2WW','7CHI','74DC','7IMP','9RET','3WHQ')
		AND	DO.[ProductBAFFCode] IN (19,20)
		AND	DO.[ErrorFlag] IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Set BeniversalCardParticipant based on OrgField5 and products selected'	

UPDATE	DO
SET		DO.[BeniversalCardParticipant] = 	CASE 
												WHEN [ProductBAFFCode] = 19 THEN 'C' 
												WHEN [ProductBAFFCode] = 20 THEN ' '
											END
FROM	DataOutEuroC22BRIFSA2007 DO
WHERE	DO.[mapJobsID] = @intJobsID
--TD# 3303	AND	DO.[AdditionalInformation] IN ('91PR','9ADR','9BST','9CHE','9ERL','9GEN','9INT','9LIF','9LMP','9MAN','9MED','9MEE','9MET','9MTN')
		AND	DO.[AdditionalInformation] IN ('91PR','92PR','93PR','4CHI','4COR','4DC','4NY','4PIT','4SF','9ADR','9INT','9BST','9CHE','9ERL','9GEN','9LIF','9LMP','9MAN','9MED','9MEE','9MET','9MTN')

		AND	DO.[ProductBAFFCode] IN (19,20)
		AND	DO.[ErrorFlag] IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Set BeniversalCardParticipant based on OrgField5 Rest of them'	

UPDATE	DO
SET		DO.[BeniversalCardParticipant] = 'N'
FROM	DataOutEuroC22BRIFSA2007 DO
WHERE	DO.[mapJobsID] = @intJobsID
		AND	DO.[ErrorFlag] IS NULL
		AND	DO.[BeniversalCardParticipant] IS NULL
		AND	DO.[ProductBAFFCode] IN (19,20)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'	

--Get EmployerID
EXEC sp_br_Euro_EmployerIDValue @intJobsID, 'DataOutEuroC22BRIFSA2007', 'EmployerID'  

--Update EmployerID  = EmployerID + OrgField5 value
/* TD #3303
	SET @varLogMsg = 'Update EmployerID'	
UPDATE	DO
SET		EmployerID = DO.[EmployerID] + ISNULL(DO.[AdditionalInformation],'')
FROM	DataOutEuroC22BRIFSA2007 DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'MemberID', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'HomePhoneNumber',	'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'Zip', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'DateofBirth',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'DateofHire',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'DateofRehire',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'EmployerHealthInsuranceEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'EmployerDentalInsuranceEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'EmployerVisionInsuranceEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC22BRIFSA2007', 'ParticipantsEffectiveDateInFSAPlan',	101, 	0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 11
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
														AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''') 
													',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	


/******************************************************************************************************
				Exclusion Logic
*******************************************************************************************************/	


		/*********************************************************
				Error out anyone who isn't a newhire, rehire
		*********************************************************/					
		SET @varLogMsg = 'Error Out Any Non-Newhires'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutEuroC22BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		ISNULL(DO.[ActionFlag],'') != 'N'
							
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			

		/*********************************************************
				Un-Error out anyone who had a class change from ineligible to eligible
		*********************************************************/					
		SET @varLogMsg = 'Clear Error Flag For Class Change From Ineligible To Eligible'
		
		UPDATE	DO
		SET		[ErrorFlag] = NULL
		FROM	DataOutEuroC22BRIFSA DO
					INNER JOIN ArchiveDataOutEuroC22BRIFSA ADO
										ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
										AND	ADO.[PersonsID]			=	DO.[PersonsID]
										AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
				
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		ISNULL(ADO.[EmploymentStatus],'') IN ('PT','NE')
		AND		ISNULL(DO.[EmploymentStatus],'') = 'FT'
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
						
			
		/*********************************************************
				Un-Error out anyone who is a rehire
		*********************************************************/					
		SET @varLogMsg = 'Clear Error Flag For Class Change From Ineligible To Eligible'
		
		UPDATE	DO
		SET		[ErrorFlag] = NULL
		FROM	DataOutEuroC22BRIFSA DO
					INNER JOIN ArchiveDataOutEuroC22BRIFSA ADO
										ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
										AND	ADO.[PersonsID]			=	DO.[PersonsID]
										AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
										AND ADO.[DateofRehire]		!=	DO.[DateofRehire]
				
		WHERE	DO.[mapJobsID] = @intJobsID		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
									
			
			
		/*********************************************************
				Error out anyone who isn't a newhire, rehire or class change from ineligible to eligible
		********************************************************					
		SET @varLogMsg = 'TC - Clear Change code from file for terms added back'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutEuroC22BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		
			(
				ISNULL(DO.[ActionFlag],'') NOT IN ('C','N')
					OR	(
							ISNULL(DO.[ActionFlag],'') = 'C'
								AND
							ISNULL(DO.[EmploymentStatus],'') = 'FT'
								AND
							ISNULL(ADO.[EmploymentStatus],'') NOT IN ('PT','NE')
						)	
				
				
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
		
					*/	


	
	END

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
