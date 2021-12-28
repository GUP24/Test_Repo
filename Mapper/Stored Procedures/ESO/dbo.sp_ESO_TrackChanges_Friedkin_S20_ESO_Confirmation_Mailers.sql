CREATE PROCEDURE stage.sp_ESO_TrackChanges_Friedkin_S20_ESO_Confirmation_Mailers
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/********************************************************************************************
Purpose :	This Proc will run Job ESO track change logic for the 
			Friedkin S20 ESO Confirmation Mailers

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Anthony					01/28/2009 TD#3167 (BAEDI) 

									
History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 80
SET		@intJobsID 			= 1257
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_Friedkin_S20_ESO_Confirmation_Mailers]	@intEmployersID, 
																			@intJobsID,
																			@intLogLoadID,
																			@intTestMode,
																			@intAuditMode,
																			@intTrackChanges
*********************************************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)
DECLARE @vcRegValue				int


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

SET @varStoredProc = 'sp_ESO_TrackChanges_Friedkin_S20_ESO_Confirmation_Mailers'


/********************************************************************************************

	 	Mailer Inclusion/Exclusion Logic
	 	
********************************************************************************************/	

	/**************************************************************************************
		 Do not send Employees where their hire date is 65 days before file creation date 
		 SET ErrorFlag and MiscField165 = 1 when they are NULL and Hirdate is < 65 
	**************************************************************************************/		
	SET @varLogMsg = 'Error #1 - Do not send records until 65 days after hire date'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	'1'
	from DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ErrorFlag] IS NULL
	AND		DATEDIFF(day, DO.[HireDate], getdate()) <= 65
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/**************************************************************************************
		 Send Employees where their hire date is equal to or after 65 days of the file creation date 
		 SET ErrorFlag and MiscField165 = null when Hirdate is >= 65 
	**************************************************************************************/		
	/*
	SET @varLogMsg = 'Error #1 - Send records 65 days after hire date'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	null
			[MiscField165]	=	null
			[ActionFlag]	=	'N'
	from DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[MiscField165] = '1'
	AND		DATEDIFF(day, DO.[HireDate], getdate()) >= 65
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	*/
	/**************************************************************************************
		 Do not send Employees where the file creation date is 32 days past their ClassDate
		 (Persons66) AND PreviouseeClassID = 50 but eeClassID IS NOT EQUAL TO 50 
	**************************************************************************************/		
	SET @varLogMsg = 'Error #2 - Do not send records until 32 days after Class date'

	UPDATE	DO
	SET		[ErrorFlag] 	= 	'2'
	from DataOutESO DO 
		 Inner Join Persons66 P on DO.PersonsID = P.[PersonsID]
		 AND DO.[mapJobsID] = P.[mapJobsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[eeClassID] != 50
	AND		P.[PreviouseeClassID] = 50
	AND		DATEDIFF(day, P.[ClassDate], getdate()) <= 32
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
	/**************************************************************************************
		 Send Employees where their hire date is 65 days on or after file creation date 
		 SET ErrorFlag and MiscField165 = 1 when they are NULL and Hirdate is < 65 
	**************************************************************************************/		
	SET @varLogMsg = 'Send records 65 days on or after hire date that were previously errored out'

	UPDATE	DO
	SET		[ActionFlag] 	= 	'N'
	from DataOutESO DO Inner Join ArchiveDataOutESO ADO 
					   ON DO.[PersonsID] = ADO.[PersonsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ErrorFlag] IS NULL
	AND		ADO.[ErrorFlag] = '1'
	AND		DATEDIFF(day, DO.[HireDate], getdate()) >= 65
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
	/**************************************************************************************
		 Send Employees where their file creation date is >= 32 days past their ClassDate
	**************************************************************************************/		
	SET @varLogMsg = 'Send records 32 days on or after Class Date changed and were previously errored out'

	UPDATE	DO
	SET		[ActionFlag] 	= 	'N'
	from DataOutESO DO Inner Join ArchiveDataOutESO ADO 
						ON DO.[PersonsID] = ADO.[PersonsID]
	     			    Inner Join Persons66 P on DO.PersonsID = P.[PersonsID]
						AND DO.[mapJobsID] = P.[mapJobsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[eeClassID] != 50
	AND		P.[PreviouseeClassID] = 50
	AND		ADO.[ErrorFlag] = '2'
	AND		DATEDIFF(day, P.[ClassDate], getdate()) >= 32
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/********************************************************************************************

	 	END Mailer Inclusion/Exclusion Logic
	 	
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
