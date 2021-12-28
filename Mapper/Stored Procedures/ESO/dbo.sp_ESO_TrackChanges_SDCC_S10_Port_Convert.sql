create procedure stage.sp_ESO_TrackChanges_SDCC_S10_Port_Convert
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
			SDCC S10 Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/10/2008 TD#3051 (BAEDI) and ITG #84364

			Gopala					08/07/2008	TD #3051 (BAEDI) and ITG #86536
									Added logic to exclude records with loss of
									coverage date > run date
									
			Richard W Collins		11/06/2008 	TD #3198 (BAEDI) and ITG #93529
									Added logic to error out records missing event indicator
									
History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 1222
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_SDCC_S10_Port_Convert]	@intEmployersID, 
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

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 1222
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_SDCC_S10_Port_Convert'

/********************************************************************************************

	 	Event Indicator Logic Section
	 	
********************************************************************************************/	

	/*************************************************************************
		 Event Indicator to T for Termination
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to T for Termination - Not BAFF Class 58' 

	UPDATE	DO
	SET		[Event] 	= 	'T'
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camClasses CL
				ON	CL.[eeClassID]				=	P.[eeClassID]
			INNER JOIN ArchiveDataOutESO AS ADO			
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
				AND ADO.[eePersonStatusID] 		= 	14
				AND	ISNULL(DO.[ActionFlag],'') 	!= ISNULL(ADO.[ActionFlag],'')				
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 1 		-- Termination
	AND		CL.[EmployerKey]		<> '58'		
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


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
	AND 	P.[eePersonStatusID] 	IN (5,13,15,16)
	AND		DO.[ActionFlag] 		= 'T'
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
		 Event Indicator to I for Ineligible
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to I for Ineligible, eePersonStatusID = 1, Class 58'

	UPDATE	DO
	SET		[Event] 	= 	'I'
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
	AND 	P.[eePersonStatusID] 	= 1
	AND		P.[eeClassID]			= 58
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
		 Event Indicator to I for Ineligible
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to I for Ineligible, eePersonStatusID = 14, Class 61'

	UPDATE	DO
	SET		[Event] 	= 	'I'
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
	AND 	P.[eePersonStatusID] 	= 14
	AND		P.[eeClassID]			= 61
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
		 Event Indicator to V for Divorce
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to V for Divorce'

	UPDATE	DO
	SET		[Event] 								= 	'V',
			[ActionFlag] 							= 	'T',
			[SpouseVolLIFECurrentElection] 			= 	ISNULL(ADO.[SpouseVolLIFECurrentElection],'0'),
			[EmployeeBasicLIFEEffectiveDate]		=	ADO.[SpouseVolLIFEEffectiveDate],
			[EmployeeBasicLIFELossofCoverageDate] 	= 	ISNULL(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate]))
	FROM	DataOutESO AS DO
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
				ON	DO.[mapJobsID] 				= 	PC.[mapJobsID]
				AND	DO.[PersonsID]				= 	PC.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN	('16','17')
			INNER JOIN camOptions 		AS OPT
				ON	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.OptOutFlag  			=	1
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 14	-- Active
	AND 	(PC.[eeEventID] 			= 11	OR 	P.eeMaritalStatusID = 3)	-- Divorce event or marital status to divorced
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************************************
		 Event Indicator to V for Divorce - Child Life
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to V for Divorce - Child Life'

	UPDATE	DO
	SET		[Event] 								= 	'V',
			[ActionFlag] 							= 	'T',
			[ChildVolLIFECurrentElection] 			= 	ISNULL(ADO.[ChildVolLIFECurrentElection],'0'),
			[EmployeeBasicLIFEEffectiveDate]		=	ADO.[ChildVolLIFEEffectiveDate],
			[EmployeeBasicLIFELossofCoverageDate] 	= 	ISNULL(PC.[CoverageEndDate],DateAdd(d,-1,PC.[CoverageBeginDate]))
	FROM	DataOutESO AS DO
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
				ON	DO.[mapJobsID] 				= 	PC.[mapJobsID]
				AND	DO.[PersonsID]				= 	PC.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN	('12','18')
			INNER JOIN camOptions 		AS OPT
				ON	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.OptOutFlag  			=	1
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 14	-- Active
	AND 	(PC.[eeEventID] 			= 11	OR 	P.eeMaritalStatusID = 3)	-- Divorce event or marital status to divorced
	AND		ISNULL(DO.[SpouseVolLIFECurrentElection],'0') = '0'
	AND		DO.[EmployeeBasicLIFEEffectiveDate]	IS NULL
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
	SET		[TerminationDate] 		= 	ISNULL(P.[TerminationDate],P.[ClassDate])
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverage66 AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'I'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Termination Date - Divorce
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event V - Divorce'

	UPDATE	DO
	SET		[TerminationDate] 					= 	ISNULL(PC.[EventDate],DO.[EmployeeBasicLIFELossofCoverageDate])
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
				ON	DO.[mapJobsID] 				= 	PC.[mapJobsID]
				AND	DO.[PersonsID]				= 	PC.[PersonsID]
				AND	PC.[eeEventID]				=	11
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN	('12','16','17','18')				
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
			Field AD, 	Master Field #33 	- EmployeeBasicLIFELossofCoverageDate
	*************************************************************************/

	SET @varLogMsg = 'Field AF, Master Field #33 - EmployeeBasicLIFELossofCoverageDate'

	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	= PC.[CoverageEndDate] 
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverage66 AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'15'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]			
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[Event] != 'V'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



	/*************************************************************************
			Remove Employee Coverages for Death or Divorce Event Indicators
	*************************************************************************/

	SET @varLogMsg = 'Remove Employee Coverages for Death Indicator'

	UPDATE	DO
	SET		[EmployeeBasicLIFECoverage] 		= NULL,
			[EmployeeBasicADDCoverage]			= NULL,
			[EmployeeVolLIFECurrentElection] 	= NULL,
			[EmployeeVolADDCurrentElection] 	= NULL,
			[EmployeeVolLTDEffectiveDate]		= NULL
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[Event] in ('D','V')  -- D = Death, V = Divorce
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		

	/*************************************************************************
		 Override Life & ADD Date Logic for Divorce & Death Events
	*************************************************************************/	
	
	SET @varLogMsg = 'Override Life & ADD Date Logic for Death Event - Child Coverage Not Plan B'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverage66 AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'18'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[BAFFClassID] != '5'
	AND		DO.[Event] IN ('D')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

	SET @varLogMsg = 'Override Life & ADD Date Logic for Death Event - Spouse Coverage Not Plan B'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverage66 AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'16'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[BAFFClassID] != '5'
	AND		DO.[Event] IN ('D')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		

	SET @varLogMsg = 'Override Life & ADD Date Logic for Death Event - Child Coverage Plan B'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverage66 AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'12'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[BAFFClassID] = '5'
	AND		DO.[Event] IN ('D')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

	SET @varLogMsg = 'Override Life & ADD Date Logic for Death Event - Spouse Coverage Plan B'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverage66 AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'17'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[BAFFClassID] = '5'
	AND		DO.[Event] IN ('D')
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
	AND		ISNULL(DO.[EmployeeBasicADDCoverage],'0') = '0'
	AND		ISNULL(DO.[EmployeeVolLIFECurrentElection],'0') = '0'
	AND		ISNULL(DO.[EmployeeVolADDCurrentElection],'0') = '0'
	AND		ISNULL(DO.[SpouseVolLIFECurrentElection],'0') = '0'
	AND		ISNULL(DO.[ChildVolLIFECurrentElection],'0') = '0'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
		 Do not sent records with null termination date (extended benefits)
	*************************************************************************/		
	SET @varLogMsg = 'Error #2 - Do not sent records with all zero volumes'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	'2'
	FROM	DataOutESO AS DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[TerminationDate] IS NULL
	AND		DO.[Event] != 'V'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			

	/*************************************************************************
		 Do not sent records with loss of coverage date > run date
		 TD #3051
	*************************************************************************/		
	SET @varLogMsg = 'Error #3 - Do not sent records with loss of coverage date > run date'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	'3'
	FROM	DataOutESO AS DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	AND		cast(DO.[EmployeeBasicLIFELossofCoverageDate] as datetime) > GETDATE()
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
	/*************************************************************************
		 Do not sent records without a EmployeeBasicLIFEEffectiveDate
		 (Divorce event with coverage active)
	*************************************************************************/		
	SET @varLogMsg = 'Error #4 - Do not sent records without a EmployeeBasicLIFEEffectiveDate'
	
	UPDATE	DO
	SET		[ErrorFlag] 	= 	'4'
	FROM	DataOutESO AS DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] = 'T'
	AND		DO.[ErrorFlag] IS NULL
	AND		ISNULL(DO.[EmployeeBasicLIFEEffectiveDate],'') = ''
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
	
	/*************************************************************************
		 TD #3198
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
