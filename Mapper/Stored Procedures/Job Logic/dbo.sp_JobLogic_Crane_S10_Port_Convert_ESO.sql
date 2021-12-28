CREATE PROCEDURE [Stage].[sp_JobLogic_Crane_S10_Port_Convert_ESO]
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
			data feed from Precept - Crane to ESO for Port / Convert

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/19/2007	TD #2655 (BAEDI) and ITG #67960

History:	Richard W Collins		05/07/2008	TD #2978 (BAEDI) and ITG #80144
			Modified logic to records sent previously
			Added logic for product 15
			
			Anthony Bowman			10/16/2008	TD #3129
			Modified Termination Date to use ClassDate for Ineligible Records
			Modified Term Dates from 75 to 72 days.
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 107
SET		@intJobsID 			= 1139
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Crane_S10_Port_Convert_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 107
	SET		@intJobsID 			= 1139
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Crane_S10_Port_Convert_ESO'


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
SET @varLogMsg = 'REMOVE CoverageRecords from PersonCoverage50 to improve performance'

-- REMOVE CoverageRecords from PersonCoverage50 to improve performance
DELETE PC
FROM PersonCoverage50 PC
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	1
WHERE mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Employee Basic Life - Current Volume & EffectiveDate
*************************************************************************/
SET @varLogMsg = 'EE Basic Life Current Volume & EffectiveDate'

UPDATE	DO
SET		[EEBasicLifeVolume] 		= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar),
		[BasicLifeEffectiveDate]	=	PC.[CoverageBeginDate]
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		TD #2978 (Product 15)
		Employee Basic Life - Current Volume & EffectiveDate 
*************************************************************************/
SET @varLogMsg = 'EE Basic Life Current Volume & EffectiveDate (Product 15)'

UPDATE	DO
SET		[EEBasicLifeVolume] 		= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar),
		[BasicLifeEffectiveDate]	=	PC.[CoverageBeginDate]
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'15'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
/*************************************************************************
		Employee Vol Life - Current Volume & Effective Date
*************************************************************************/
SET @varLogMsg = 'EE Vol Life Current Volume & EffectiveDate'

UPDATE	DO
SET		[EEVolLifeCurrentVolume] 	= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar),
		[VolLifeEffectiveDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Employee Basic AD&D - Current Volume
*************************************************************************/
SET @varLogMsg = 'EE Basic AD&D Current Volume'

UPDATE	DO
SET		[EEBasicADDVolume] 			= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar)
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'7'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Employee Vol AD&D - Current Volume
*************************************************************************/
SET @varLogMsg = 'EE Vol AD&D Current Volume'

UPDATE	DO
SET		[EEVolADDCurrentVolume] 	= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar)
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'8'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Spouse Life - Current Volume
*************************************************************************/
SET @varLogMsg = 'SP Life Current Volume'

UPDATE	DO
SET		[SPLifeCurrentVolume] 		= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar)
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	
/*************************************************************************
		Spouse AD&D - Current Volume
*************************************************************************/
SET @varLogMsg = 'SP AD&D Current Volume'

UPDATE	DO
SET		[SPADDCurrentVolume] 		= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar)
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'10'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Child Life - Current Volume
*************************************************************************/
SET @varLogMsg = 'CH Life Current Volume'

UPDATE	DO
SET		[CHLifeCurrentVolume] 		= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar)
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	
/*************************************************************************
		Child AD&D - Current Volume
*************************************************************************/
SET @varLogMsg = 'CH AD&D Current Volume'

UPDATE	DO
SET		[CHADDCurrentVolume] 		= 	CAST(CAST(ISNULL(PC.[Volume],0) as int) as varchar)
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'12'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		EE LTD - Current Volume and Benefit& BenefitDate
*************************************************************************/
SET @varLogMsg = 'EE LTD Current Volume and Benefit & BenefitDate'

UPDATE	DO
SET		[EELTDCurrentVolume] 		= 	CASE WHEN OPT.[EmployerKey] = '3' THEN '40' ELSE '60' END,
		[EELTDCurrentBenefit]		=	CASE WHEN OPT.[EmployerKey] = '3' THEN '5000' ELSE '8000' END,
		[LTDEffectiveDate]		=	PC.[CoverageBeginDate]
FROM	DataOutCraneS10UnumESO DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'36'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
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

--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'BirthDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'HireDate',	101, 	0

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'Salary'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'EEBasicLifeVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'EEVolLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'EEBasicADDVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'EEVolADDCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'SPLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'SPADDCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'CHLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'CHADDCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'EELTDCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'EELTDCurrentBenefit'




--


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
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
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
				
		UPDATE	DO
		SET		[LastName] 			= UPPER(P.[LastName]),
				[FirstName] 		= UPPER(P.[FirstName]),
				[MiddleInitial] 	= LEFT(UPPER(P.[MiddleName]),1),
				[StreetAddress1] 	= UPPER(P.[Address]),
				[StreetAddress2] 	= UPPER(P.[Address2]),
				[City]				= UPPER(P.[City]),
				[State]				= UPPER(P.[State]),
				[ZipCode]			= P.[Zip],
				[BirthDate]			= P.[DateOfBirth],
				[HireDate]			= P.[HireDate]
		FROM	DataOutCraneS10UnumESO DO
				INNER JOIN Persons50 P
					ON P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		

		/*************************************************************************
			 Event Indicator to T for Termination
		*************************************************************************/		
		SET @varLogMsg = 'Update Event Indicator to T for Termination'
		
		UPDATE	DO
		SET		[Event] 	= 	'T'
		FROM	DataOutCraneS10UnumESO AS DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID]			=	DO.[mapJobsID]
					AND	P.[PersonsID]			=	DO.[PersonsID]
				INNER JOIN ArchiveDataOutCraneS10UnumESO AS ADO			
					ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND ADO.[eePersonStatusID] 	= 	14
					AND	ISNULL(DO.[ActionFlag],'') != ISNULL(ADO.[ActionFlag],'')
		WHERE	DO.[mapJobsID] 			= @intJobsID
		AND 	P.[eePersonStatusID] 	= 1
		AND		DO.[ActionFlag] 		= 'T'
		AND		DO.[BAFFClassID] IN ('01','02','03','04','05','06','07')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
					

		/*************************************************************************
			 Event Indicator to D for Death
		*************************************************************************/		
		
		SET @varLogMsg = 'Update Event Indicator to D for Death'
		
		UPDATE	DO
		SET		[Event] 	= 	'D',
				[EEVolLifeCurrentVolume] 	= '0',
				[EEVolADDCurrentVolume] 	= '0',
				[EEBasicLifeVolume]			= '0',
				[EEBasicADDVolume]			= '0',
				[EELTDCurrentVolume]		= '0',
				[EELTDCurrentBenefit]		= '0',
				[LTDEffectiveDate]			= NULL
		FROM	DataOutCraneS10UnumESO AS DO
				INNER JOIN ArchiveDataOutCraneS10UnumESO AS ADO			
					ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ISNULL(DO.[ActionFlag],'') != ISNULL(ADO.[ActionFlag],'')
				INNER JOIN PersonOrgDateValue50 POD 
					ON	POD.[mapJobsID]		=	DO.[mapJobsID]
					AND	POD.[PersonsID]		=	DO.[PersonsID]
					AND	POD.[OrgDate3] IS NOT NULL
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'	
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*************************************************************************
			 Event Indicator to I for Ineligible
		*************************************************************************/		
		
		SET @varLogMsg = 'Update Event Indicator to I for Ineligible'
		
		UPDATE	DO
		SET		[Event] 	= 	'I'
		FROM	DataOutCraneS10UnumESO AS DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID]			=	DO.[mapJobsID]
					AND	P.[PersonsID]			=	DO.[PersonsID]
				INNER JOIN camClasses CL
					ON	CL.[EmployersID]		=	P.[EmployersID]
					AND	CL.[eeClassID]			=	P.[eeClassID]
				INNER JOIN ArchiveDataOutCraneS10UnumESO AS ADO			
					ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ISNULL(DO.[ActionFlag],'') != ISNULL(ADO.[ActionFlag],'')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND 	DO.[eePersonStatusID] 	= 14
		AND		DO.[ActionFlag] = 'T'	
		AND		CL.[EmployerKey] IN ('10','11')
		AND		ADO.[BAFFClassID] IN ('01','02','03','04','05','06','07')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
			 Event Indicator to R for Retirement
		*************************************************************************/		
		
		SET @varLogMsg = 'Update Event Indicator to R for Retirement'
		
		UPDATE	DO
		SET		[Event] 	= 	'R'
		FROM	DataOutCraneS10UnumESO AS DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID]			=	DO.[mapJobsID]
					AND	P.[PersonsID]			=	DO.[PersonsID]
				INNER JOIN camClasses CL
					ON	CL.[EmployersID]		=	P.[EmployersID]
					AND	CL.[eeClassID]			=	P.[eeClassID]
				INNER JOIN ArchiveDataOutCraneS10UnumESO AS ADO			
					ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ISNULL(DO.[ActionFlag],'') != ISNULL(ADO.[ActionFlag],'')
				INNER JOIN PersonOrgDateValue50 POD 
					ON	POD.[mapJobsID]		=	DO.[mapJobsID]
					AND	POD.[PersonsID]		=	DO.[PersonsID]
					AND	POD.[OrgDate2] IS NOT NULL
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND 	P.[eePersonStatusID]   = 1
		AND		ADO.[eePersonStatusID] = 14
		--AND		ADO.[BAFFClassID] IN ('01','02','03','04','05','06','07')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			
		/*************************************************************************
			 Termination and LossOfCoverageDate Logic for T,R,D
		*************************************************************************/		
		
		SET @varLogMsg = 'Termination and LossOfCoverageDate Logic for T,R,D'
		
		UPDATE	DO
		SET		[TerminationDate] 	= 	CASE
											WHEN [Event] = 'T' THEN P.[TerminationDate]
											WHEN [Event] = 'R' THEN POD.[OrgDate2]
											WHEN [Event] = 'D' THEN POD.[OrgDate3]
										END,
				[LossOfCoverageDate] = 	CASE
											WHEN [Event] = 'T' THEN P.[TerminationDate]
											WHEN [Event] = 'R' THEN POD.[OrgDate2]
											WHEN [Event] = 'D' THEN POD.[OrgDate3]
										END									
										
		FROM	DataOutCraneS10UnumESO AS DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID]		=	DO.[mapJobsID]
					AND P.[PersonsID]		=	DO.[PersonsID]
				LEFT JOIN PersonOrgDateValue50 POD 
					ON	POD.[mapJobsID]		=	P.[mapJobsID]
					AND	POD.[PersonsID]		=	P.[PersonsID]
				INNER JOIN PersonCoverage50 PC
					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON	PROD.[EmployersID]	=	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					-- TD #2978 (Added '15' to the list)
					AND	PROD.[EmployerKey]	IN ('7','8','10','12','13','14','15','16','18','36')
				INNER JOIN camOptions OPT
					ON	OPT.[EmployersID]	=	PC.[EmployersID]
					AND	OPT.[ProductsID]	=	PC.[ProductsID]
					AND	OPT.[OptionsID]		=	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND 	ISNULL(DO.[Event],'') IN ('T','R','D')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
		/**********************************************************************************************
			TD #3129
					TAB: Change TerminationDate to ClassDate 
		**********************************************************************************************/		
	
		/*************************************************************************
			 Termination and LossOfCoverageDate Logic for I
		*************************************************************************/		
		SET @varLogMsg = 'Termination and LossOfCoverageDate Logic for I'
				
		UPDATE	DO
		SET		[TerminationDate] 	= 	P.[ClassDate],
				[LossOfCoverageDate] = 	PC.[CoverageEndDate]

		FROM	DataOutCraneS10UnumESO AS DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN PersonOrgDateValue50 POD 
					ON	POD.[mapJobsID]		=	DO.[mapJobsID]
					AND	POD.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 PC
					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts PROD
					ON	PROD.[EmployersID]	=	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					-- TD #2978 (Added '15' to the list)
					AND	PROD.[EmployerKey]	IN ('7','8','10','12','13','14','15','16','18','36')
				INNER JOIN camOptions OPT
					ON	OPT.[EmployersID]	=	PC.[EmployersID]
					AND	OPT.[ProductsID]	=	PC.[ProductsID]
					AND	OPT.[OptionsID]		=	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND 	ISNULL(DO.[Event],'') IN ('I')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			

	
		/*************************************************************************
			 Class change to BAFFClassID = '07' do not get reported on Port/Convert
		*************************************************************************/		
		SET @varLogMsg = 'Error #1 - Class change to BAFFClassID = 07 do not get reported on Port/Convert'
				
		UPDATE	DO
		SET		[ErrorFlag] 	= 	'1'
		FROM	DataOutCraneS10UnumESO AS DO
				INNER JOIN ArchiveDataOutCraneS10UnumESO AS ADO			
					ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ISNULL(DO.[ActionFlag],'') != ISNULL(ADO.[ActionFlag],'')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND 	ISNULL(DO.[BAFFClassID],'')  = '07'
		AND 	ISNULL(ADO.[BAFFClassID],'') !='07'
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		/*************************************************************************
			 Do not sent records with all zero volumes
		*************************************************************************/		
		SET @varLogMsg = 'Error #2 - Do not sent records with all zero volumes'
				
		UPDATE	DO
		SET		[ErrorFlag] 	= 	'2'
		FROM	DataOutCraneS10UnumESO AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[EEVolLifeCurrentVolume],'0') = '0'
		AND		ISNULL(DO.[EEVolADDCurrentVolume],'0') = '0'
		AND		ISNULL(DO.[EEBasicLifeVolume],'0') = '0'
		AND		ISNULL(DO.[EEBasicADDVolume],'0') = '0'
		AND		ISNULL(DO.[SPLifeCurrentVolume],'0') = '0'
		AND		ISNULL(DO.[SPADDCurrentVolume],'0') = '0'
		AND		ISNULL(DO.[CHLifeCurrentVolume],'0') = '0'
		AND		ISNULL(DO.[CHADDCurrentVolume],'0') = '0'
		AND		ISNULL(DO.[EELTDCurrentVolume],'0') = '0'
		AND		ISNULL(DO.[EELTDCurrentBenefit],'0') = '0'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
			
		/**********************************************************************************************
			TD #3129
					TAB: Change Termination Date exclusion from 75 days to 72 days
		**********************************************************************************************/		
		/*************************************************************************
			 Do not sent records with termination date beyond 72 days in the past
		*************************************************************************/
		
		SET @varLogMsg = 'Error #3 - Do not sent records with termination date beyond 72 days in the past'
				
		UPDATE	DO
		SET		[ErrorFlag] 	= 	'3'
		FROM	DataOutCraneS10UnumESO AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DateDiff(d,Cast(DO.[TerminationDate] as datetime),getdate()) > 72
		AND		DO.[TerminationDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			

		/*************************************************************************
			 Do not sent records with Loss of Coverage date beyond 72 days in the past
		*************************************************************************/		
		SET @varLogMsg = 'Error #4 - Do not sent records with Loss of Coverage date beyond 72 days in the past'
				
		UPDATE	DO
		SET		[ErrorFlag] 	= 	'4'
		FROM	DataOutCraneS10UnumESO AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DateDiff(d,Cast(DO.[LossOfCoverageDate] as datetime),getdate()) > 72
		AND		DO.[LossOfCoverageDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		/**********************************************************************************************	
				TD #2987
				Error Records already sent previously
		**********************************************************************************************/
		SET @varLogMsg = 'Error #90 - Error records sent previously'
		
		UPDATE	DO
		SET		[ErrorFlag] 	= 	'90'
		FROM	DataOutCraneS10UnumESO DO
				inner join  ArchiveDataOutCraneS10UnumESO ADO
					ON	DO.mapJobsID = ADO.mapJobsID
					AND DO.PersonsID = ADO.PersonsID
					AND DO.ActionFlag = ADO.ActionFlag
					AND DO.ActionFlag = 'T'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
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


SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'BirthDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'HireDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'BasicLifeEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'VolLifeEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'LTDEffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'LossOfCoverageDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCraneS10UnumESO', 'TerminationDate',	101, 	0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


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