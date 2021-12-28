create procedure stage.sp_ESO_TrackChanges_Northside_S10_Port_Convert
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
Purpose :	This Proc will run Job ESO track change logic for the 
			Northside S10 Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		05/28/2008 TD#3002 (BAEDI) and ITG #80144

			Gopala					08/08/2008	TD# 3002
									Added/Modified logic for Divorce, Dependent over age 
									(inc. logic to use Campus tables instead of 66 tables)

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 1208
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_Northside_S10_Port_Convert]	@intEmployersID, 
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

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)



/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 1208
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_Northside_S10_Port_Convert'

/********************************************************************************************

	 	Event Indicator Logic Section
	 	
********************************************************************************************/	

	/*************************************************************************
		 Event Indicator to T for Termination
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to T for Termination'

	UPDATE	DO
	SET		[Event] 	= 	'T'
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN ArchiveDataOutESO AS ADO			
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
				AND ADO.[eePersonStatusID] 		= 	14
				AND	ISNULL(DO.[ActionFlag],'') 	!= ISNULL(ADO.[ActionFlag],'')
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	in (1, 5, 6, 13, 15, 16) -- Termination
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************
		 Event Indicator to D for Death
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to D for Death'

	UPDATE	DO
	SET		[Event] 	= 	'D'
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN ArchiveDataOutESO AS ADO			
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
				AND ADO.[eePersonStatusID] 		= 	14
				AND	ISNULL(DO.[ActionFlag],'') 	!= ISNULL(ADO.[ActionFlag],'')
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 2	-- Death
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************
		 Event Indicator to I for Ineligible -- class change
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to I for Ineligible'

	UPDATE	DO
	SET		[Event] 	= 	'I'
	FROM	DataOutESO AS DO
			INNER JOIN PersonsCampus P
				ON	P.[mapJobsID]			=	DO.[mapJobsID]
				AND	P.[PersonsID]			=	DO.[PersonsID]
			INNER JOIN camClasses CL
				ON	CL.[EmployersID]		=	P.[EmployersID]
				AND	CL.[eeClassID]			=	P.[eeClassID]
			INNER JOIN ArchiveDataOutESO AS ADO			
				ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
				AND	ADO.[PersonsID]			=	DO.[PersonsID]
				AND	ISNULL(DO.[ActionFlag],'') != ISNULL(ADO.[ActionFlag],'')
	WHERE	DO.[mapJobsID] = @intJobsID
	AND 	DO.[eePersonStatusID] 	= 14
	AND		DO.[ActionFlag] = 'T'	
	AND		CL.[EmployerKey] IN ('3')
	AND		ADO.[BAFFClassID] IN ('1')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
		 Event Indicator to I for Ineligible - Dep over age  TD #3002
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to I for Ineligible - 1'

	UPDATE	DO
	SET		[Event] 	= 	'I',
			[ActionFlag]	= 'TD',
			[ChildVolLIFECurrentElection] = ADO.[ChildVolLIFECurrentElection]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]			=	DO.[mapJobsID]
				AND	P.[PersonsID]			=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND PC.[eeEventID]				=	9	-- over age
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'18'
			INNER JOIN ArchiveDataOutESO AS ADO			
				ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
				AND	ADO.[PersonsID]			=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND 	DO.[eePersonStatusID] 	= 14
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************
		 Event Indicator to R for Retirement
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to R for Retirement'

	UPDATE	DO
	SET		[Event] 	= 	'R'
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN ArchiveDataOutESO AS ADO			
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
				AND ADO.[eePersonStatusID] 		= 	14
				AND	ISNULL(DO.[ActionFlag],'') 	!= ISNULL(ADO.[ActionFlag],'')
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 3	-- Retirement
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
		 Event Indicator to V for Divorce -- TD #3002
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to V for Divorce'

	UPDATE	DO
	SET		[Event] 	= 	'V',
			[ActionFlag]	= 'T',
			[SpouseVolLIFECurrentElection] 	= ADO.[SpouseVolLIFECurrentElection],
			[ChildVolLIFECurrentElection] 	= ADO.[ChildVolLIFECurrentElection]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND PC.[eeEventID]				IN (11,85)  --Divorce events
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN	('16','18')
			INNER JOIN ArchiveDataOutESO AS ADO			
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
				AND ADO.[eePersonStatusID] 		= 	14
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 14	-- active
--	AND		DO.[ActionFlag] 		IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
/********************************************************************************************

	 	END Event Indicator Logic Section
	 	
********************************************************************************************/	




/********************************************************************************************

	 	Termination Date Logic
	 	
********************************************************************************************/	


	/*************************************************************************
			Termination Date - Termination
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event T - Termination'

	UPDATE	DO
	SET		[TerminationDate] 		= 	P.[TerminationDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
			Termination Date - Death
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event D - Death'

	UPDATE	DO
	SET		[TerminationDate] 		= 	P.[DeathDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'D'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Termination Date - Retirement
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event R - Retirement'

	UPDATE	DO
	SET		[TerminationDate] 		= 	P.[RetirementDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'R'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Termination Date - Ineligible
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event I - Ineligible'

	UPDATE	DO
	SET		[TerminationDate] 		= 	PC.[EventDate] 	-- TD #3002
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'1'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'I'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Termination Date - Ineligible dependents
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event I - Ineligible'

	UPDATE	DO
	SET		[TerminationDate] 		= 	PC.[EventDate] 	-- TD #3002
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'18'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'I'
	AND		DO.[ActionFlag]	= 'TD'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	/*************************************************************************
			Termination Date - Divorce
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event V - Divorce'

	UPDATE	DO
	SET		[TerminationDate] 		= 	PC.[EventDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND PC.[eeEventID]				IN (11,85)  --Divorce events
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('16','18')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'V'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/********************************************************************************************

	 	END Termination Date Logic
	 	
********************************************************************************************/	

	

/********************************************************************************************

	 	Custom Logic
	 	
********************************************************************************************/	

	/*************************************************************************
			Update Salary and Current Supp Life Volumefor Terms
	*************************************************************************/

	SET @varLogMsg = 'Salary and Current Supp Life Volume Update for terms'

	UPDATE	DO
	SET		[Salary]							= ISNULL(PSV.[Salary1Value], DO.[Salary]),
			[EmployeeVolLIFECurrentElection] 	= 	ISNULL(PC.[Volume],'0'),
			[EmployeeVolADDCurrentElection]		=	ISNULL(PC.[Volume],'0')
	FROM	DataOutESO AS DO
		INNER JOIN PersonSalaryValueCampus AS PSV
			ON	PSV.[mapJobsID]				=	DO.[mapJobsID]
			AND	PSV.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverageCampus AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] IN ('T')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
			Field AF, 	Master Field #33 	- EmployeeBasicLIFELossofCoverageDate
	*************************************************************************/

	SET @varLogMsg = 'Field AF, Master Field #33 - EmployeeBasicLIFELossofCoverageDate'

	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	= ISNULL(PC.[CoverageEndDate], DO.[TerminationDate])
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'1'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] IN ('T','TD')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Remove Employee Coverages for Dependent over age Event Indicators
	*************************************************************************/

	SET @varLogMsg = 'Remove Employee Coverages for Dep over age Event Indicators'

	UPDATE	DO
	SET		[EmployeeBasicLIFECoverage] 		= NULL,
			--[EmployeeBasicLIFEEffectiveDate] 	= NULL, TD #3002
			[EmployeeVolLIFECurrentElection] 	= NULL,
			[EmployeeVolADDCurrentElection] 	= NULL,
			[EmployeeBasicADDCoverage]			= NULL,
			[EmployeeVolLTDEffectiveDate]		= NULL,
			[MiscField1]						= NULL,
			[MiscField2]						= NULL,
			[ActionFlag]	= 'T'
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'TD'
	AND		DO.[Event] in ('I')  
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Remove Employee Coverages for Death or Divorce Event Indicators
	*************************************************************************/

	SET @varLogMsg = 'Remove Employee Coverages for Death or Divorce Event Indicators'

	UPDATE	DO
	SET		[EmployeeBasicLIFECoverage] 		= NULL, 
			--[EmployeeBasicLIFEEffectiveDate] 	= NULL, TD #3002
			[EmployeeVolLIFECurrentElection] 	= NULL,
			[EmployeeVolADDCurrentElection] 	= NULL,
			[EmployeeBasicADDCoverage]			= NULL,
			[EmployeeVolLTDEffectiveDate]		= NULL,
			[MiscField1]						= NULL,
			[MiscField2]						= NULL
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[Event] in ('D','V')  -- D = Death, V = Divorce
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Make Fields NULL if Zeros TD #3002
	*************************************************************************/

	SET @varLogMsg = 'Remove Employee Coverages if zeros'

	UPDATE	DO
	SET		
			[EmployeeVolLIFECurrentElection] 	= NULL
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		cast(DO.[EmployeeVolLIFECurrentElection] as money) = 0
	
	UPDATE	DO
	SET		
			[EmployeeVolADDCurrentElection] 	= NULL
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		cast(DO.[EmployeeVolADDCurrentElection] as money) = 0

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
/********************************************************************************************

	 	END	Custom Date Logic
	 	
********************************************************************************************/	
		
		


/********************************************************************************************

	 	Port Convert Elimination Logic
	 	
********************************************************************************************/	

		
	/*************************************************************************
		 Do not sent records with all zero volumes
	*************************************************************************/		
	SET @varLogMsg = 'Error #1 - Do not sent records with all zero volumes'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	'1'
	FROM	DataOutESO AS DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	AND		ISNULL(DO.[EmployeeBasicLIFECoverage],'0') = '0'
	AND		ISNULL(DO.[EmployeeVolLIFECurrentElection],'0') = '0'
	AND		ISNULL(DO.[EmployeeBasicADDCoverage],'0') = '0'
	AND		ISNULL(DO.[EmployeeVolADDCurrentElection],'0') = '0'
	AND		ISNULL(DO.[SpouseVolLIFECurrentElection],'0') = '0'
	AND		ISNULL(DO.[ChildVolLIFECurrentElection],'0') = '0'
	AND		ISNULL(DO.[MiscField2],'0') = '0'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
		 Do not sent records with no Event Indicators
	*************************************************************************/		
	SET @varLogMsg = 'Error #1 - Do not sent records no Event Indicators'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	'2'
	FROM	DataOutESO AS DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] IS NOT NULL
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[Event]	IS NULL
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
			Do Not send records that have Medical opt outs
	*************************************************************************/

	SET @varLogMsg = 'Error out Medical Opt Outs'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	'3'
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'1'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
				AND OPT.[OptOutFlag]			= '1'
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
--	AND		DO.[ErrorFlag] IS NULL

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/********************************************************************************************

	 	END Port Convert Elimination Logic
	 	
********************************************************************************************/	



SET NOCOUNT OFF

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
