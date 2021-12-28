CREATE PROCEDURE stage.sp_ESO_TrackChanges_Colorado_PERA_S22_New_Hire_Mailer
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
			Colorado PERA S22 New Hire Mailer

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		08/26/2008 TD#3070 (BAEDI) and ITG #86536

History:	Jeremy Gannaway			07/01/2013 QC#164663
			-Removed 72 day Hire Date logic and added logic to identify ReHires
			
			Jeremy Gannaway			07/14/2013 QC#164663
			-Added back 72 day Hire Date logic
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 68
SET		@intJobsID 			= 1231
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_Colorado_PERA_S22_New_Hire_Mailer]	@intEmployersID, 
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

	SET 	@intEmployersID		= 68
	SET		@intJobsID 			= 1231
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_Colorado_PERA_S22_New_Hire_Mailer'

/********************************************************************************************

	 	Termination Reason  Logic Section
	 	
********************************************************************************************/	


	/**********************************************************************************************	
		 - Mark (Rehires) with a 'C'

	**********************************************************************************************/
	UPDATE 	DO
	SET 	[ActionFlag] = 'C'
	FROM	DataOutESO AS DO
			INNER JOIN ArchiveDataOutESO AS ADO
				ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
				AND ADO.[PersonsID] 	= 	DO.[PersonsID] 
	WHERE 	DO.[mapJobsID] = @intJobsID
	AND		DO.[ActionFlag] IS NULL
	AND		ADO.[ActionFlag] = 'T'

	/**********************************************************************************************	
		 - Err out all except 'N' (new hires) and 'C' (Rehires)

	**********************************************************************************************/
	UPDATE	DO
	SET		DO.[ErrorFlag] = '1'
	FROM	DataOutESO DO
			INNER JOIN	ArchiveDataOutESO ADO
				ON	DO.[MapperID]		=	ADO.[MapperID]
				AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		ISNULL(DO.[ErrorFlag],'') = ''
	AND		DO.[ActionFlag] NOT IN ('N', 'C')

	/**********************************************************************************************	
		 - Err out Change records for non-rehires 

	**********************************************************************************************/
	UPDATE	DO
	SET		DO.[ErrorFlag] = '2'
	FROM	DataOutESO DO
			INNER JOIN	ArchiveDataOutESO ADO
				ON	DO.[MapperID]		=	ADO.[MapperID]
				AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		ISNULL(DO.[ErrorFlag],'') = ''
	AND		DO.[ActionFlag] IN ('C')
	AND		DO.[eePersonStatusID] != 14

	/**********************************************************************************************	
		 - Err out records with death status 
	**********************************************************************************************/
	UPDATE	DO
	SET		DO.[ErrorFlag] = '3'
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[eePersonStatusID] = 2
	AND		ISNULL(DO.[ErrorFlag],'') = ''
	AND		DO.[ActionFlag] IS NOT NULL

/********************************************************************************************

	 	END  Termination Reason  Logic Section
	 	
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
	AND		DO.[TerminationReason] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
			Termination Date - Retirement
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event R - Retirement'

	UPDATE	DO
	SET		[TerminationDate] 		= 	POD.[OrgDate2]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonOrgDateValue50 POD
				ON	POD.[mapJobsID]				=	DO.[mapJobsID]
				AND	POD.[PersonsID]				=	DO.[PersonsID]				
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[TerminationReason] = 'R'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/********************************************************************************************

	 	END Termination Date Logic
	 	
********************************************************************************************/	

/********************************************************************************************

	 	EXCLUSION LOGIC
	 	
********************************************************************************************/	


	/*************************************************************************
			Hire Date > 72 Days
	*************************************************************************/

	SET @varLogMsg = 'Error #1 - Hire Date > 72 Days'

	UPDATE	DO
	SET		[ErrorFlag] 		= 	'1'
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DateDiff(d,CAST(P.[HireDate] as datetime),getdate()) > 72
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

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
