CREATE PROCEDURE stage.sp_ESO_TrackChanges_Marvell_S10_Port_Convert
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
			Marvell S10 Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		06/05/2008 TD#2997 (BAEDI) and ITG #82435

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 109
SET		@intJobsID 			= 1212
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_Marvell_S10_Port_Convert]	@intEmployersID, 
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

	SET 	@intEmployersID		= 109
	SET		@intJobsID 			= 1212
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_Marvell_S10_Port_Convert'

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
	AND		DO.[BAFFClassID]		in ('1','30')
	AND 	P.[eePersonStatusID] 	in (1) -- Termination
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************
		 Event Indicator to D for Death
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to D for Death'

	UPDATE	DO
	SET		[Event] 	= 	'D',
			[MiscField1] = NULL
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
	AND		DO.[BAFFClassID]		in ('1','30')
	AND 	P.[eePersonStatusID] 	= 2	-- Death
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************
		 Event Indicator to I for Ineligible
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to I for Ineligible - BAFF Class 1 or 30, eePersonStatusID = 10'

	UPDATE	DO
	SET		[Event] 	= 	'I'
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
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
	AND		CL.[EmployerKey]		in 	('1','30')
	AND 	DO.[eePersonStatusID] 	= 14
	AND 	P.[eePersonStatusID] 	= 10
	AND		DO.[ActionFlag] = 'T'	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
		 Event Indicator to I for Ineligible
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to I for Ineligible - BAFF Class Change from 1 or 30 to 10,20,40 and eePersonStatusID = 10'

	UPDATE	DO
	SET		[Event] 	= 	'I'
	FROM	DataOutESO AS DO
			INNER JOIN ArchiveDataOutESO AS ADO
				ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
				AND	ADO.[PersonsID]			=	DO.[PersonsID]
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]			=	DO.[mapJobsID]
				AND	P.[PersonsID]			=	DO.[PersonsID]
			INNER JOIN camClasses CL
				ON	CL.[EmployersID]		=	P.[EmployersID]
				AND	CL.[eeClassID]			=	P.[eeClassID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		CL.[EmployerKey]		in 	('10','20', '40')
	AND		ADO.[BAFFClassID]		in 	('1','30')
	AND 	DO.[eePersonStatusID] 	= 14
	AND		DO.[ActionFlag] = 'T'	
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
	AND		DO.[BAFFClassID]		in ('1','30')
	AND 	P.[eePersonStatusID] 	= 3	-- Retirement
	AND		DO.[ActionFlag] 		= 'T'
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
	SET		[TerminationDate] 		= 	P.[LeaveOfAbsenceDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 AS P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'I'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
	/*************************************************************************
			Termination Date - Ineligible
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event I - Ineligible'

	UPDATE	DO
	SET		[TerminationDate] 		= 	P.[ClassDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 AS P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'I'
	AND		DO.[TerminationDate] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/********************************************************************************************

	 	END Termination Date Logic
	 	
********************************************************************************************/	



/********************************************************************************************

	 	Custom Logic
	 	
********************************************************************************************/	


	/*************************************************************************
			Field AA Master Field #33
			- EmployeeBasicLIFELossofCoverageDate
	*************************************************************************/

	SET @varLogMsg = 'Field AA Master Field #33 - EmployeeBasicLIFELossofCoverageDate'

	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate]	=	PC.[CoverageEndDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverage66 AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'13'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Remove Employee Coverages for Death or Divorce Event Indicators
	*************************************************************************/

	SET @varLogMsg = 'Remove Employee Coverages for Death or Divorce Event Indicators'

	UPDATE	DO
	SET		[EmployeeBasicLIFECoverage] 		= NULL,
			[EmployeeBasicLIFEEffectiveDate] 	= NULL,
			[EmployeeBasicADDCoverage] 			= NULL,
			[EmployeeVolLIFECurrentElection] 	= NULL,
			[EmployeeVolADDCurrentElection]		= NULL
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[Event] in ('D','V')  -- D = Death, V = Divorce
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
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
		 Do not sent records without an Event Indicator
	*************************************************************************/		
	SET @varLogMsg = 'Error #5 - Do not sent records without an Event Indicator'
	
	UPDATE	DO
	SET		[ErrorFlag] 	= 	'5'
	FROM	DataOutESO AS DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	AND		ISNULL(DO.[Event],'') = ''
	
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
