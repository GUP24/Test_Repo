CREATE PROCEDURE stage.sp_ESO_TrackChanges_Caseys_S10_Port_Convert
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
			Friedkin S10 Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala					01/02/2009 TD#3169 (BAEDI) 

									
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


EXEC 	[dbo].[sp_ESO_TrackChanges_Caseys_S10_Port_Convert]	@intEmployersID, 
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

DECLARE	@vcRegValue				varchar(255)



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

SET @varStoredProc = 'sp_ESO_TrackChanges_Caseys_S10_Port_Convert'

/********************************************************************************************

	 	Event Indicator Logic Section
	 	
********************************************************************************************/	


/********************************************************************************************

	 	END Event Indicator Logic Section
	 	
********************************************************************************************/	




/********************************************************************************************

	 	Termination Date Logic
	 	
********************************************************************************************/	

	SET @varLogMsg = 'Employee Termination Date - Termination'

	UPDATE	DO
	SET		[TerminationDate] 		= 	P.[TerminationDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[ActionFlag] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




/********************************************************************************************

	 	END Termination Date Logic
	 	
********************************************************************************************/	



/********************************************************************************************

	 	Custom Logic
	 	
********************************************************************************************/	


/*************************************************************************
		Field P, 	Master Field #33 - EmployeeBasicLIFELossofCoverageDate
*************************************************************************/

SET @varLogMsg = 'Employee EmployeeBasicLIFELossofCoverageDate - Product 13'

UPDATE	DO
SET		[EmployeeBasicLIFELossofCoverageDate]	=	CONVERT(varchar, PC.[CoverageEndDate], 101),
		ActionFlag = 'T'
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverageCampus AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'13'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		PC.[CoverageEndDate] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'Employee EmployeeBasicLIFELossofCoverageDate - Product 6'

UPDATE	DO
SET		[EmployeeBasicLIFELossofCoverageDate]	=	CONVERT(varchar, PC.[CoverageEndDate], 101),
		ActionFlag = 'T'
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverageCampus AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'6'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		PC.[CoverageEndDate] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/********************************************************************************************

	 	END	Custom Date Logic
	 	
********************************************************************************************/	
		

/********************************************************************************************

	 	Port Convert Elimination Logic
	 	
********************************************************************************************/	

		
SET @varLogMsg = 'Error #99 - Error records sent previously'

UPDATE	DO
SET		ErrorFlag = '99'
FROM	DataOutESO DO
		INNER JOIN ArchiveDataOutESO ADO
			ON 	DO.[mapJobsID] 	= ADO.[mapJobsID]
			AND DO.[PersonsID] 	= ADO.[PersonsID]
			AND DO.[ActionFlag]	= ADO.[ActionFlag]
			AND DO.[ActionFlag] = 'T'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




DECLARE @intSendNoTermsPastXDays as int
	
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'ESO_PC_SendNoTermsPastXDays',
							@vcRegValue OUTPUT

IF(ISNULL(@vcRegValue,'') != '')
BEGIN

	-- check to see that registry key is numeric
	IF(ISNumeric(@vcRegValue) = 1)
	BEGIN

	SET @intSendNoTermsPastXDays = CAST(@vcRegValue as int)

	SET @varLogMsg = 'Error #98 - Error records sent too many days in the past'

	UPDATE	DO
	SET		ErrorFlag = '98'
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[ErrorFlag] IS NULL
	AND		DO.[ActionFlag] = 'T'
	AND		DateDiff(d,CAST(DO.[EmployeeBasicLIFELossofCoverageDate] as datetime),getdate()) > @intSendNoTermsPastXDays
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	END

END		

/*************************************************************************
	 Do not sent Employees with Death Status
*************************************************************************/		
SET @varLogMsg = 'Error #1 - Do not sent Employees in death status'

UPDATE	DO
SET		[ErrorFlag] 	= 	'1'
FROM	DataOutESO AS DO
		INNER JOIN Persons66 P
			ON	P.[mapJobsID]				=	DO.[mapJobsID]
			AND	P.[PersonsID]				=	DO.[PersonsID]
			AND P.[eePersonStatusID]		= 	'2' -- Death Status
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/********************************************************************************************

	 	END Port Convert Elimination Logic
	 	
********************************************************************************************/	



/*************************************************************************
BUSINESS RULES - ESO Formatting
*************************************************************************/
SET @varLogMsg = 'Business Rules - ESO Master Formatting Complete - Post Track Changes'

EXEC sp_br_ESO_MasterFormatting 	@intEmployersID, @intJobsID, @intLogLoadID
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
