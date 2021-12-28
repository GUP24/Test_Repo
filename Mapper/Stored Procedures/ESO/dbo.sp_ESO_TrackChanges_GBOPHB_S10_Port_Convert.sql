CREATE PROCEDURE stage.sp_ESO_TrackChanges_GBOPHB_S10_Port_Convert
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
			GBOPHB S10 Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/07/2008	TD#3193 (BAEDI) and ITG #93529

History:	Gopala					03/06/2009	TD #3420
												- Added logic for Event S = Reduced Benefits
			Jeremy Gannaway			03/08/2011	QC #118476
												- Added eePersonStatusID 4, 17, 20 to 'Event Indicator to I for Ineligible' for people
												  on LOA but in the ineligible class 12				 
			Bobby Viall				06/29/2011	QC#128718
												- Corrected logic for 'Event NOT S - EmployeeBasicADDCoverage - PROD 7'
			Bobby Viall				10/03/2011	QC#139923
												- Changed the setting of TerminationDate from P.TerminationDate to P.ClassDate
												

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 119
SET		@intJobsID 			= 1277
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_GBOPHB_S10_Port_Convert]	@intEmployersID, 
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

	SET 	@intEmployersID		= 119
	SET		@intJobsID 			= 1277
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_GBOPHB_S10_Port_Convert'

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
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 1 		-- Termination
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
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 3	-- Retirement
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
		 Event Indicator to I for Ineligible
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to I for Ineligible, eePersonStatusID = 4, 14, 17, or 20, eeClass 12'

	UPDATE	DO
	SET		[Event] 	= 	'I'
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camClasses AS CL			
				ON	CL.[eeClassID]				=	P.[eeClassID]
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	IN (4, 14, 17, 20)					--QC #118476 added 4, 17, 20
	AND		P.[eeClassID]			= 12
	AND		DO.[ActionFlag] 		= 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
		 Event Indicator to D for Death
	*************************************************************************/	
	/*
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

*/
	/*************************************************************************
		 Event Indicator to V for Divorce
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to V for Divorce'

	UPDATE	DO
	SET		[Event] 								= 	'V',
			[ActionFlag] 							= 	'T',
			[SpouseVolLIFECurrentElection] 			= 	ISNULL(ADO.[SpouseVolLIFECurrentElection],'0'),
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
				AND	PROD.[EmployerKey]			IN	('15','16')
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
				AND	PROD.[EmployerKey]			IN	('17','18')
			INNER JOIN camOptions 		AS OPT
				ON	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.OptOutFlag  			=	1
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND 	P.[eePersonStatusID] 	= 14	-- Active
	AND 	(PC.[eeEventID] 			= 11	OR 	P.eeMaritalStatusID = 3)	-- Divorce event or marital status to divorced
	AND		ISNULL(DO.[SpouseVolLIFECurrentElection],'0') = '0'
	AND		DO.[EmployeeBasicLIFEEffectiveDate]	IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
		 Event Indicator to S for Reduced Benefits - TD #3420
	*************************************************************************/		
	SET @varLogMsg = 'Update Event Indicator to S - Reduced Benefits opt out'

	UPDATE	DO
	SET		[Event] 							= 	'S',
			[ActionFlag] 						= 	'T'
	FROM	DataOutESO AS DO
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
				ON	DO.[mapJobsID] 				= 	PC.[mapJobsID]
				AND	DO.[PersonsID]				= 	PC.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN	('7','13','15','17')
			INNER JOIN camOptions 		AS OPT
				ON	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.OptOutFlag  			=	1
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND		DO.[EmployersLocationID] <> ADO.[EmployersLocationID]
	AND		DO.[BAFFClassID]	<> 12
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	SET @varLogMsg = 'Update Event Indicator to S - Reduced Benefits vol change'

	UPDATE	DO
	SET		[Event] 							= 	'S',
			[ActionFlag] 						= 	'T'
	FROM	DataOutESO AS DO
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
				ON	DO.[mapJobsID] 				= 	PC.[mapJobsID]
				AND	DO.[PersonsID]				= 	PC.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN	('7','13','15','17')
			INNER JOIN camOptions 		AS OPT
				ON	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.OptOutFlag  			=	0
	WHERE	DO.[mapJobsID] 			= @intJobsID
	AND		DO.[EmployersLocationID] <> ADO.[EmployersLocationID]
	AND		DO.[BAFFClassID]	<> 12
	AND		(
				(DO.[MiscField150]	< ADO.[MiscField150]) OR 
				(DO.[MiscField153]	< ADO.[MiscField153]) OR 
				(DO.[MiscField156]	< ADO.[MiscField156]) OR 
				(DO.[MiscField159]	< ADO.[MiscField159])
			)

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
/*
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
*/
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
	SET		[TerminationDate] 		= 	P.[ClassDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonCoverageCampus AS PC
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
	Volume fields update - begin
*************************************************************************/

	/*************************************************************************
			Field X, 	Master Field #30 	- EmployeeBasicLIFECoverage
	*************************************************************************/

	SET @varLogMsg = 'Event S - EmployeeBasicLIFECoverage - Prod 13 non opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFECoverage] 	=  CASE WHEN
								CAST((CAST(ADO.[MiscField153] as decimal) - CAST(PC.[Volume] as decimal)) as decimal) < 0
									THEN '0'
								ELSE
								CAST((CAST(ADO.[MiscField153] as decimal) - CAST(PC.[Volume] as decimal)) as Varchar(25))
							   END
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND PC.[CoverageEndDate]		IS NULL
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('13')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				-- RWC Mods
				-- AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
/*

	-- RWC MODS
	JEANETTE ABBOTT, ssn: 263-66-1906 
	location change-drop EE Basic Life S Event
	Incorrect-column U and Z should contain loss of coverage date for product 13 
	ISD Reads for loss of coverage date:When column D = S AND OptionID now 99 for Product 13,  15, 17,  OR  7 send CoverageBeginDate - 1 for OptionID 99
	
			Fix for this:
	---->> Also-Column X should not be Zero - this person is losing 23,000 in EE Basic Life product 13 due to this location change.

	SET @varLogMsg = 'Event S - EmployeeBasicLIFECoverage - Prod 13  opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFECoverage] 	=  PC.[Volume]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND PC.[CoverageEndDate]		IS NULL
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('13')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	1
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
*/
	/*************************************************************************
			Field AE, 	Master Field #113 	- MiscField2
	*************************************************************************/

	SET @varLogMsg = 'Event S - MiscField2 - PROD 15'

	UPDATE	DO
	SET		[MiscField2] 	=  CASE WHEN
								CAST((CAST(ADO.[MiscField156] as decimal) - CAST(PC.[Volume] as decimal)) as decimal) < 0
									THEN '0'
								ELSE
								CAST((CAST(ADO.[MiscField156] as decimal) - CAST(PC.[Volume] as decimal)) as Varchar(25))
							   END
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND PC.[CoverageEndDate]		IS NULL
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('15')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AE, 	Master Field #113 	- MiscField2
	*************************************************************************/

	SET @varLogMsg = 'Event S - MiscField2 - PROD 15 - opt out'

	UPDATE	DO
	SET		[MiscField2] 	=  ADO.[MiscField156]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('15')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	1
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AE, 	Master Field #113 	- MiscField2
	*************************************************************************/

	SET @varLogMsg = 'Event NOT S - MiscField2'

	UPDATE	DO
	SET		[MiscField2] 	=  ISNULL(PC.[Volume],'0')
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('15')
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event]  in ('T', 'R', 'I' ,'V')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AF, 	Master Field #114 	- MiscField3
	*************************************************************************/

	SET @varLogMsg = 'Event S - MiscField3 - PROD 17'

	UPDATE	DO
	SET		[MiscField3] 	=  CASE WHEN
								CAST((CAST(ADO.[MiscField159] as decimal) - CAST(PC.[Volume] as decimal)) as decimal) < 0
									THEN '0'
								ELSE
								CAST((CAST(ADO.[MiscField159] as decimal) - CAST(PC.[Volume] as decimal)) as Varchar(25))
							   END
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND PC.[CoverageEndDate]		IS NULL
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('17')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AF, 	Master Field #114 	- MiscField3
	*************************************************************************/

	SET @varLogMsg = 'Event S - MiscField3 - PROD 17 - opt out'

	UPDATE	DO
	SET		[MiscField3] 	=  ADO.[MiscField159]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('17')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	1
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AE, 	Master Field #114 	- MiscField3
	*************************************************************************/

	SET @varLogMsg = 'Event NOT S - MiscField3'

	UPDATE	DO
	SET		[MiscField3] 	=  ISNULL(PC.[Volume],'0')
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('17')
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event]  in ('T', 'R', 'I' ,'V')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
			Field AH, 	Master Field #46 	- EmployeeBasicADDCoverage
	*************************************************************************/

	SET @varLogMsg = 'Event S - EmployeeBasicADDCoverage - PROD 7'

	UPDATE	DO
	SET		[EmployeeBasicADDCoverage] 	=  CASE WHEN
								CAST((CAST(ADO.[MiscField150] as decimal) - CAST(PC.[Volume] as decimal)) as decimal) < 0
									THEN '0'
								ELSE
								CAST((CAST(ADO.[MiscField150] as decimal) - CAST(PC.[Volume] as decimal)) as Varchar(25))
							   END
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('7')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AH, 	Master Field #46 	- EmployeeBasicADDCoverage
	*************************************************************************/

	SET @varLogMsg = 'Event S - EmployeeBasicADDCoverage - PROD 7 - opt out'

	UPDATE	DO
	SET		[EmployeeBasicADDCoverage] 	=  ADO.[MiscField150]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('7')
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	1
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AH, 	Master Field #46 	- EmployeeBasicADDCoverage
	*************************************************************************/

	SET @varLogMsg = 'Event NOT S - EmployeeBasicADDCoverage - PROD 7'

	UPDATE	DO
	SET		[EmployeeBasicADDCoverage] 	=  ISNULL(PC.[Volume],'0')
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN  ('7')
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event]  in ('T', 'R', 'I' ,'V')
	AND		DO.[ActionFlag] IS NOT NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Volume fields update - end
*************************************************************************/

/*************************************************************************
	Date fields update - begin
*************************************************************************/

	/*************************************************************************
			Field AD, 	Master Field #33 	- EmployeeBasicLIFELossofCoverageDate
	*************************************************************************/

	SET @varLogMsg = 'Event T,R,I - EmployeeBasicLIFELossofCoverageDate - Prod 13'

	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	= PC.[CoverageEndDate] 
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
	AND		DO.[Event] in ('T','I','R')
	AND		DO.[ActionFlag] ='T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Field AD, 	Master Field #33 	- EmployeeBasicLIFELossofCoverageDate
	*************************************************************************/

	SET @varLogMsg = 'Event T,R,I - EmployeeBasicLIFELossofCoverageDate - Prod 14'

	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	= ISNULL([EmployeeBasicLIFELossofCoverageDate],PC.[CoverageEndDate] )
	FROM	DataOutESO AS DO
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
	AND		DO.[Event] in ('T','I','R')
	AND		DO.[ActionFlag] ='T'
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
		 Override LifeEffective Date Logic for Divorce
	*************************************************************************/	
	
	SET @varLogMsg = 'Override LifeEffective Date Logic for Divorce - Product 15'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'15'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[Event] IN ('V')
	AND		DO.[EmployeeBasicLIFEEffectiveDate] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

	SET @varLogMsg = 'Override LifeEffective Date Logic for Divorce - Product 16'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'16'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[Event] IN ('V')
	AND		DO.[EmployeeBasicLIFEEffectiveDate] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

	SET @varLogMsg = 'Override LifeEffective Date Logic for Divorce - Product 17'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'17'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[Event] IN ('V')
	AND		DO.[EmployeeBasicLIFEEffectiveDate] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
	
	SET @varLogMsg = 'Override LifeEffective Date Logic for Divorce - Product 18'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'18'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
	WHERE	DO.[mapJobsID] 	= 	@intJobsID
	AND		DO.[Event] IN ('V')
	AND		DO.[EmployeeBasicLIFEEffectiveDate] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	SET @varLogMsg = 'Event NOT S - EmployeeBasicLIFELossofCoverageDate - PROD 13/14'

	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	=  PC.[CoverageEndDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
				AND	PC.[CoverageEndDate]		IS NOT NULL
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			IN ('13', '14')
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event]  in ('T', 'R', 'I')
	AND		DO.[ActionFlag] IS NOT NULL


	/*************************************************************************
			Field Y, 	Master Field #32 	- EmployeeBasicLIFEEffectiveDate
						Event = S
	*************************************************************************/


	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 16  opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'16'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	1
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 18  opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  PC.[CoverageBeginDate]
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
				AND	OPT.[OptOutFlag]			=	1
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 17 not opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  ADO.[MiscField160]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'17'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 17 opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'17'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	1
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 15 not opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  ADO.[MiscField157]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 15 opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
				AND	OPT.[OptOutFlag]			=	1
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 13 not opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  ADO.[MiscField154]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) > 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'LifeEffective Date Logic -  Event S- Prod 13 opt out'

	UPDATE	DO
	SET		[EmployeeBasicLIFEEffectiveDate] 	=  PC.[CoverageBeginDate]
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
				AND	OPT.[OptOutFlag]			=	1
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) > 0
	AND		DO.[ActionFlag] IS NOT NULL

	/*************************************************************************
			EmployeeBasicLIFELossofCoverageDate - Reduced Benefits Event = S
	*************************************************************************/
	SET @varLogMsg = 'EmployeeBasicLIFELossofCoverageDate  Logic -  Event S- Prod 13'
	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	=  DateAdd(d,-1,PC.[CoverageBeginDate])
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
	-- 			RWC MODS
	--			AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	--RWC MODS
	--AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) != 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'EmployeeBasicLIFELossofCoverageDate  Logic -  Event S- Prod 15'
	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	=  DateAdd(d,-1,PC.[CoverageBeginDate])
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'EmployeeBasicLIFELossofCoverageDate  Logic -  Event S- Prod 17'
	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	=  DateAdd(d,-1,PC.[CoverageBeginDate])
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'17'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'EmployeeBasicLIFELossofCoverageDate  Logic -  Event S- Prod 7'
	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	=  DateAdd(d,-1,PC.[CoverageBeginDate])
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
				ON	PC.[mapJobsID]				=	DO.[mapJobsID]
				AND	PC.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]			=	PC.[EmployersID]
				AND	PROD.[ProductsID]			=	PC.[ProductsID]
				AND	PROD.[EmployerKey]			=	'7'
			INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]			=	PC.[EmployersID]
				AND	OPT.[ProductsID]			=	PC.[ProductsID]
				AND	OPT.[OptionsID]				=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) = 0
	AND		DO.[ActionFlag] IS NOT NULL

	SET @varLogMsg = 'EmployeeBasicLIFELossofCoverageDate  Logic -  Event S- Prod 13 opt out'
	UPDATE	DO
	SET		[EmployeeBasicLIFELossofCoverageDate] 	=  DateAdd(d,-1,PC.[CoverageBeginDate])
	FROM	DataOutESO AS DO
			INNER JOIN PersonCoverageCampus AS PC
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
				AND	OPT.[OptOutFlag]			=	0
			INNER JOIN ArchiveDataOutESO ADO
				ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
				AND	ADO.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] in ('S')
	AND CAST(DO.[EmployeeBasicLIFECoverage]  as decimal) > 0
	AND		DO.[ActionFlag] IS NOT NULL

	/*************************************************************************
			Termination Date - Reduced Benefits 
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event S - Reduced Benefits '

	UPDATE	DO
	SET		[TerminationDate] 					= 	DO.[EmployeeBasicLIFELossofCoverageDate]
	FROM	DataOutESO AS DO
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[Event] = 'S'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Date fields update - end
*************************************************************************/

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
	AND		ISNULL(DO.[SpouseVolLIFECurrentElection],'0') = '0'
	AND		ISNULL(DO.[ChildVolLIFECurrentElection],'0') = '0'
	AND		ISNULL(DO.[MiscField2],'0') = '0'
	AND		ISNULL(DO.[MiscField3],'0') = '0'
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
	AND		DO.[Event] NOT IN ('V','S')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			

	/*************************************************************************
		 Do not sent records with loss of coverage date > run date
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
