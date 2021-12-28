CREATE PROCEDURE [STAGE].[sp_JobLogic_Euro_C24_BRI_FSA_Changes]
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
			data feed from Euro to BRI for all FSA Changed Elections

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/05/2007	TD #2401 (BAEDI) and ITG #58326

History:	Richard W Collins		11/19/2007	TD #2677 (BAEDI) and ITG #67960
			Fixed issue with not using ISNULL comparison for Action Flag
			
			Eric Vaughn				3/21/2008	TD #2885 (BAEDI) and ITG #75942
			Reformatted interface per the new ISD.

			Gopala					12/12/2008	TD #3303
			Modified EmployerID Mapping. Removed Concatenation.

			Sean Macklin			24-Nov-2010	QC #108870
			Truncate OPT.OptionName to 50 characters before updating EmployerHealthInsuranceGroupName due to Option Name
			being too long for field.  Output file only uses first 15 characters.
			
			Bobby Viall				01/17/2011	
			Truncate OPT.OptionName to 50 characters before updating EmployerDentalInsuranceGroupName & EmployerVisionInsuranceGroupName
			due to Option Name being too long for field.  Output file only uses first 15 characters.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1069
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C24_BRI_FSA_Changes]		@intEmployersID, 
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
	SET		@intJobsID 			= 1069
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C24_BRI_FSA_Changes'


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

-- Update EmployerID to From OrgField5 using carEuroBRIFSA conversion table

EXEC sp_br_Euro_EmployerIDValue @intJobsID, 'DataOutEuroC24BRIFSA', 'EmployerID'

/* TD #3303
-- Append OrgField5 to EmployerID 
SET @varLogMsg = 'Append OrgField5 to EmployerID '

UPDATE	DO
SET		EmployerID = DO.[EmployerID] + ISNULL(Org5.[EmployerKey],'')
FROM	DataOutEuroC24BRIFSA DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID]				=	DO.[mapJobsID]
			AND P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonOrgValue50 AS COrg
			ON	COrg.[EmployersID]			=	P.[EmployersID]
			AND	COrg.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS Org5	
			ON	Org5.[EmployersID]			=	COrg.[EmployersID]
			AND	Org5.[OrgFieldID]			=	COrg.[OrgField5ID]			
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
	
*/	
	
	/***************************************************************************
			Update Health, Dental and Vision Insurance Group Names and Dates
	***************************************************************************/
			
	SET @varLogMsg = 'Update Health Insurance Group Name and Date'	

	UPDATE	DO
	SET		EmployerHealthInsuranceGroupName = Left (OPT.OptionName,50),
			EmployerHealthInsuranceEffectiveDate = dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
	FROM	DataOutEuroC24BRIFSA DO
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
	FROM	DataOutEuroC24BRIFSA DO
	
	WHERE	DO.[mapJobsID] = @intJobsID
	AND 	DO.[EmployerHealthInsuranceGroupName] IS NULL
	
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
	
	SET @varLogMsg = 'Update Dental Insurance Group Name and Date'	
	
	UPDATE	DO
	SET		EmployerDentalInsuranceGroupName = Left (OPT.OptionName,50),
			EmployerDentalInsuranceEffectiveDate = dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
	FROM	DataOutEuroC24BRIFSA DO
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
	FROM	DataOutEuroC24BRIFSA DO
	
	WHERE	DO.[mapJobsID] = @intJobsID
	AND 	DO.[EmployerDentalInsuranceGroupName] IS NULL
	
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
	
	
	SET @varLogMsg = 'Update Vision Insurance Group Name and Date'	
	
	UPDATE	DO
	SET		EmployerVisionInsuranceGroupName = Left (OPT.OptionName,50),
			EmployerVisionInsuranceEffectiveDate = dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
	FROM	DataOutEuroC24BRIFSA DO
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
	FROM	DataOutEuroC24BRIFSA DO
	
	WHERE	DO.[mapJobsID] = @intJobsID
	AND 	DO.[EmployerVisionInsuranceGroupName] IS NULL
	
	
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
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'MemberID', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'Zip', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'HomePhoneNumber', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'DateOfBirth',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'DateOfHire',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'DateOfRehire',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'EmployerHealthInsuranceEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'EmployerDentalInsuranceEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'EmployerVisionInsuranceEffectiveDate',	101, 	0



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
											@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
			
			
			
/******************************************************************************************************
				ChangeCode Logic 
*******************************************************************************************************/	

					
		/*********************************************************
				Election Increase (Change Code = I)
		*********************************************************/				
		SET @varLogMsg = 'TC - Election Increase - Change Code = I'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'I'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
					AND	ISNUMERIC(ADO.[NewFSAPayPeriodDeduction]) = 1
					AND	ISNUMERIC(DO.[NewFSAPayPeriodDeduction]) = 1
					AND	Cast(ISNULL(DO.[NewFSAPayPeriodDeduction],0) as decimal(18,2)) > Cast(ISNULL(ADO.[NewFSAPayPeriodDeduction],0) as decimal(18,2))
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/*********************************************************
				Election Decrease (Change Code = D)
		*********************************************************/				
		SET @varLogMsg = 'TC - Election Decrease - Change Code = D'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'D'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
					AND	ISNUMERIC(ADO.[NewFSAPayPeriodDeduction]) = 1
					AND	ISNUMERIC(DO.[NewFSAPayPeriodDeduction]) = 1
					AND	Cast(ISNULL(DO.[NewFSAPayPeriodDeduction],0) as decimal(18,2)) < Cast(ISNULL(ADO.[NewFSAPayPeriodDeduction],0) as decimal(18,2))
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/*********************************************************
				Stop Deduction (Change Code = S)
		*********************************************************/				
		SET @varLogMsg = 'TC - Stop Deduction - Change Code = S'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'S'
		FROM	DataOutEuroC24BRIFSA DO
			INNER JOIN PersonCoverage50 AS PC		
				ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
				AND	PC.[PersonsID] 		= 	DO.[PersonsID]				
			INNER JOIN camProducts AS PROD			
				ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
				AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
				AND	PROD.[EmployerKey] 	=	DO.[ProductBAFFCode]
			INNER JOIN camOptions AS OPT			
				ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
				AND	OPT.[ProductsID]	= 	PC.[ProductsID]
				AND OPT.[OptionsID] 	= 	PC.[OptionsID]
				AND	OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/*********************************************************
				EE Last Name Change (Change Code = N)
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Last Name Change - Change Code = N'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'N'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
					AND	(
							ISNULL(ADO.[LastName],'') != ISNULL(DO.[LastName],'')
								OR 
							ISNULL(ADO.[FirstName],'') != ISNULL(DO.[FirstName],'')
						)
		WHERE	DO.[mapJobsID] = @intJobsID		
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/*********************************************************
				EE Address Change (Change Code = A)
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Address Change - Change Code = A'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'A'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]						
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND	(
				ISNULL(DO.[AddressLine1],'') 	!= 	ISNULL(ADO.[AddressLine1],'')
					OR
				ISNULL(DO.[AddressLine2],'') 	!= 	ISNULL(ADO.[AddressLine2],'')
					OR
				ISNULL(DO.[City],'') 			!= 	ISNULL(ADO.[City],'')
					OR
				ISNULL(DO.[State],'') 			!= 	ISNULL(ADO.[State],'')
					OR
				ISNULL(DO.[Zip],'') 			!= 	ISNULL(ADO.[Zip],'')	
			)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/*********************************************************
				EE Employment Status Change To Ineligible (Change Code = C)
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Employment Status Change - Change Code = C'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'C'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		-- TD #2885
		AND		ISNULL(DO.[ChangeCode],'') = 'C'
		AND	(
				ISNULL(ADO.[EmploymentStatus],'') = 'FT'
					AND 
				ISNULL(DO.[EmploymentStatus],'') IN ('PT','NE')
			)					
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
	
		/*********************************************************
				EE Employment Status Change From Active To LOA (Change Code = C)
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Employment Status Change - Change Code = C'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'C'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		-- TD #2885
		AND	(
				ISNULL(ADO.[PersonStatusID],'') = 14
					AND 
				ISNULL(DO.[PersonStatusID],'') = 4
			)						
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			

		/*********************************************************
				EE Employment Status Change From LOA To Active (Change Code = C)
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Employment Status Change - Change Code = C'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'C'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		-- TD #2885
		AND	(
				ISNULL(ADO.[PersonStatusID],'') = 4
					AND 
				ISNULL(DO.[PersonStatusID],'') = 14
			)						
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
			
		/*********************************************************
				EE Payroll Mode Change (Change Code = P)
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Payroll Mode Change - Change Code = P'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'P'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
					AND	ISNULL(ADO.[FSAPayrollDeductionFrequency],'') != ISNULL(DO.[FSAPayrollDeductionFrequency],'') 
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		/*********************************************************
				EE Insurance Change To Coverage Level (Change Code = H)
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Employment Status Change - Change Code = C'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'H'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
					AND	(
							(ISNULL(ADO.[EmployerHealthInsuranceGroupName],'') != ISNULL(DO.[EmployerHealthInsuranceGroupName],'')
								AND
							ISNULL(DO.[EmployerHealthInsuranceGroupName],'') != 'NOMED')
								OR	
							(ISNULL(ADO.[EmployerDentalInsuranceGroupName],'') != ISNULL(DO.[EmployerDentalInsuranceGroupName],'')
								AND
							ISNULL(DO.[EmployerDentalInsuranceGroupName],'') != 'NODEN')
								OR
							(ISNULL(ADO.[EmployerVisionInsuranceGroupName],'') != ISNULL(DO.[EmployerVisionInsuranceGroupName],'')
								AND
							ISNULL(DO.[EmployerVisionInsuranceGroupName],'') != 'NOOPT')											
						)
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
			
		/*********************************************************
				EE Insurance Add New Product (Change Code = O)
		*********************************************************/				
		SET @varLogMsg = 'EE Insurance Add New Product (Change Code = O)'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'O'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'N'
		AND		ISNULL(DO.[ChangeCode],'') NOT LIKE '%O%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			

		/*********************************************************
				EE Change Misc Fields (Change Code = O)
		*********************************************************/				
		SET @varLogMsg = 'EE Insurance Add New Product (Change Code = O)'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'O'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
					AND	(	
							ISNULL(DO.[EmployerID],'') != ISNULL(ADO.[EmployerID],'')
								OR
							ISNULL(DO.[HomePhoneNumber],'') != ISNULL(ADO.[HomePhoneNumber],'')
								OR
							ISNULL(DO.[EmailAddress],'') != ISNULL(ADO.[EmailAddress],'')
								OR
							ISNULL(DO.[DateOfBirth],'') != ISNULL(ADO.[DateOfBirth],'')
								OR
							ISNULL(DO.[DateOfHire],'') != ISNULL(ADO.[DateOfHire],'')
								OR
							ISNULL(DO.[DateOfRehire],'') != ISNULL(ADO.[DateOfRehire],'')								
						)
		WHERE	DO.[mapJobsID] > 0
		AND		ISNULL(DO.[ChangeCode],'') NOT LIKE '%O%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
					
		/*********************************************************
				Set Change Code to 'O' For All Other Scenarios (Change Code = O) EXCEPT TERMINATION
		*********************************************************/				
		SET @varLogMsg = 'TC - EE Employment Status Change - Change Code = C'
		
		UPDATE	DO
		SET		[ChangeCode] = ISNULL(DO.[ChangeCode],'') + 'O'
		FROM	DataOutEuroC24BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID	
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND		[ChangeCode] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
			
			
		/*********************************************************
				Clear Change code from file for terms added back
		*********************************************************/					
		SET @varLogMsg = 'TC - Clear Change code from file for terms added back'
		
		UPDATE	DO
		SET		[ChangeCode] = NULL
		FROM	DataOutEuroC24BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		ISNULL(DO.[ActionFlag],'') = 'T'
		AND		ISNULL(DO.[ChangeCode],'') != 'S'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			



/******************************************************************************************************
				Effective Date of Change Logic 
*******************************************************************************************************/	



		/*********************************************************
				Effective Date of Change Logic - New Hires
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - New Hires'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = PC.[CoverageBeginDate],
				[AdditionalInformation] = 'EffectiveDateOfChange = New Hires'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN PersonCoverage50 PC
					ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'N'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
			
		/*********************************************************
				Effective Date of Change Logic - Stop deduction or Stop Deduction and Termination
		*********************************************************/
		SET @varLogMsg = 'Effective Date of Change Logic - Stop deduction'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = ISNULL(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate])),
				[AdditionalInformation] = 'EffectiveDateOfChange = Stop deduction'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN PersonCoverage50 PC
					ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ChangeCode],'') = 'S'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

			
		/*********************************************************
				Effective Date of Change Logic - Address Change only
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Address Change only'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = P.[AddressChangeDate],
				[AdditionalInformation] = 'EffectiveDateOfChange = Address Change'
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	P.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND		DO.[ChangeCode] = 'A'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



		/*********************************************************
				Effective Date of Change Logic - EmployerID Change
		*********************************************************/				
		SET @varLogMsg = 'Effective Date of Change Logic - EmployerID Change'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = P.[LocationChangeDate]
		FROM	DataOutEuroC24BRIFSA DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID]		=	DO.[mapJobsID]
					AND P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID	
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		-- TD #2885
		AND		ISNULL(DO.[ChangeCode],'') = 'O'
		AND		ISNULL(DO.[EmployerID],'') != ISNULL(ADO.[EmployerID],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		
		/*********************************************************
				Effective Date of Change Logic - Change to EmploymentStatus PT or NE
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Change to EmploymentStatus PT or NE'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = ISNULL(PC.[CoverageEndDate],DO.[ClassDate]),
				[AdditionalInformation] = 'EffectiveDateOfChange = Change to EmploymentStatus PT or NE'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
					INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
						ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	ADO.[PersonsID]			=	DO.[PersonsID]
						AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		-- TD #2885
		AND		ISNULL(DO.[ChangeCode],'') = 'C'
		AND		ISNULL(DO.[PersonStatusID],'') = 14
		AND	(
				ISNULL(DO.[EmploymentStatus],'') in ('PT', 'NE')
					AND
				ISNULL(ADO.[EmploymentStatus],'') = 'FT'
			)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
			
		/*********************************************************
				Effective Date of Change Logic - Change From LOA To Active
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Change From LOA To Active'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = DO.[LOAReturnDate],
				[AdditionalInformation] = 'Effective Date of Change Logic - Change From LOA To Active'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
					INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
						ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	ADO.[PersonsID]			=	DO.[PersonsID]
						AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		-- TD #2885
		AND		ISNULL(DO.[ChangeCode],'') = 'C'
		AND	(
				ISNULL(ADO.[PersonStatusID],'') = 4
					AND
				ISNULL(DO.[PersonStatusID],'') = 14
			)				
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
			
		/*********************************************************
				Effective Date of Change Logic - Change From Active To LOA
		*********************************************************/		
		SET @varLogMsg = 'EffectiveDateOfChange = Change from Active To LOA'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = DO.[LOADate],
				[AdditionalInformation] = 'EffectiveDateOfChange = Change from Active To LOA'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
					INNER JOIN ArchiveDataOutEuroC24BRIFSA ADO
						ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	ADO.[PersonsID]			=	DO.[PersonsID]
						AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]						
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		-- TD #2885
		AND		ISNULL(DO.[ChangeCode],'') = 'C'
		AND	(
				ISNULL(ADO.[PersonStatusID],'') = 14
					AND
				ISNULL(DO.[PersonStatusID],'') = 4
			)				
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
			
		/*********************************************************
				Effective Date of Change Logic - Change in PayPeriodCostOnly
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Change in PayPeriodCostOnly'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = PC.[CoverageCostChangeDate],
				[AdditionalInformation] = 'EffectiveDateOfChange = Change in PayPeriodCostOnly'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND		ISNULL(DO.[ChangeCode],'') in ('I','D')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/*********************************************************
				Effective Date of Change Logic - Change in PayCycle
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Change in PayCycle'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = PC.[CoverageCostChangeDate],
				[AdditionalInformation] = 'EffectiveDateOfChange = Change in PayCycle'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		-- TD #2677
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND		ISNULL(DO.[ChangeCode],'') = 'P'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/*********************************************************
				Effective Date of Change Logic - Insurance Change
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Insurance Change'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = PC.[CoverageBeginDate],
				[AdditionalInformation] = 'Effective Date of Change Logic - Insurance Change'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND		ISNULL(DO.[ChangeCode],'') = 'H'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/*********************************************************
				Effective Date of Change Logic - Multiple Including I or D, Excluding S
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Multiple Including I or D, Excluding S'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = PC.[CoverageCostChangeDate],
				[AdditionalInformation] = 'Effective Date of Change Logic - Multiple Including I or D, Excluding S'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND		LEN(DO.[ChangeCode]) > 1
		AND	(
				ISNULL(DO.[ChangeCode],'') LIKE '%I%'
					OR
				ISNULL(DO.[ChangeCode],'') LIKE '%D%'
			)
		AND 	ISNULL(DO.[ChangeCode],'') NOT LIKE '%S%'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			

		/*********************************************************
				Effective Date of Change Logic - Multiple Excluding I and D, Including S
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - Multiple Excluding I and D, Including S'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = PC.[CoverageEndDate],
				[AdditionalInformation] = 'Effective Date of Change Logic - Multiple Excluding I and D, Including S'
		FROM	DataOutEuroC24BRIFSA DO
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camProducts PROD
						ON	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'') = 'C'
		AND		LEN(DO.[ChangeCode]) > 1
		AND	(
				ISNULL(DO.[ChangeCode],'') NOT LIKE '%I%'
					OR
				ISNULL(DO.[ChangeCode],'') NOT LIKE '%D%'
			)
		AND 	ISNULL(DO.[ChangeCode],'') LIKE '%S%'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
			
		/*********************************************************
				Effective Date of Change Logic - No other applicible change
		*********************************************************/		
		SET @varLogMsg = 'Effective Date of Change Logic - No other applicible change'
		
		UPDATE	DO
		SET		[EffectiveDateOfChange] = getdate(),
				[AdditionalInformation] = 'EffectiveDateOfChange = No other applicible change'
		FROM	DataOutEuroC24BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NOT NULL
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EffectiveDateOfChange] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
			
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*********************************************************
				Remove Records added back from Archive as ActionFlag = "T"
				when no ChangeCode is found 
		*********************************************************/		
		SET @varLogMsg = 'Remove Records added back from Archive as ActionFlag = T when no ChangeCode is found '
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutEuroC24BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ChangeCode],'') = ''
		AND		ISNULL(DO.[ActionFlag],'') = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*********************************************************
				Remove Newhire Records 
		*********************************************************/		
		SET @varLogMsg = 'Remove Newhire Records'
		
		UPDATE	DO
		SET		[ErrorFlag] = '2'
		FROM	DataOutEuroC24BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag],'') = 'N'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		
		
		

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'EffectiveDateOfChange',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC24BRIFSA', 'DateOfTermination',	101, 	0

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