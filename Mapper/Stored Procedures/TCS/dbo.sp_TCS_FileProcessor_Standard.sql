create procedure stage.sp_TCS_FileProcessor_Standard
        (  
		        @intEmployersID		as int,   
		        @intJobsID			as int,  
		        @intLogLoadID		as int,  
		        @intTestMode		as int,  
		        @intAuditMode		as int,  
		        @intTrackChanges	as int   
        )  


AS


/******************************************************************
Purpose :	This Proc will run standard TCS Inbound/Outbound File Processor logic

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Bobby Viall		04/20/2010		QC#3757 (BAEDI)

History:	Jeremy			09/17/2010			
			-Moved the conversion step to occur immediately following dynamic
			mapping.
			-Fixed a bug to so that the customer name is updated correctly.
			
			Sean Macklin	16-Jul-2012
			-Added 	purge of DataOutTCSCustomReporting table
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 20001
SET		@intJobsID 			= 1382
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_TCS_FileProcessor_Standard]	@intEmployersID, 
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

DECLARE @varParamList			varchar(200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)

DECLARE @intAddBackTerm			int
DECLARE @intAddBackChange		int
DECLARE	@vcRegValue				varchar(255)

DECLARE @varCustomerNumber		varchar(255)
DECLARE @varCustomerName		varchar(255)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 20001
	SET		@intJobsID 			= 1382
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc	= 'sp_TCS_FileProcessor_Standard'



/*************************************************************************
	Purge DataOutTCS tables
*************************************************************************/
SET @varLogMsg = 'Purge DataOutTCS tables'

DELETE	FROM DataOutTCSHeader		WHERE mapJobsID = @intJobsID
DELETE	FROM DataOutTCSDemo			WHERE mapJobsID = @intJobsID
DELETE	FROM DataOutTCSCoverage		WHERE mapJobsID = @intJobsID
DELETE	FROM DataOutTCSDeduction	WHERE mapJobsID = @intJobsID
DELETE	FROM DataOutTCSFMLA1		WHERE mapJobsID = @intJobsID
DELETE	FROM DataOutTCSFMLA2		WHERE mapJobsID = @intJobsID
DELETE	FROM DataOutTCSTrailer		WHERE mapJobsID = @intJobsID
DELETE	FROM DataOutTCSCustomReporting WHERE mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	Retrieve TCS Data for Customer
*************************************************************************/
SET @varLogMsg = 'Retrieve TCS JobRegistry values for Customer'

EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT	
EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_CustomerName',@varCustomerName OUTPUT
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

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
SET @varLogMsg = 'Conversions for TCS DataOut Tables'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Apply TCS Customer Number to all tables if JobRegistry key exists
*************************************************************************/
IF(ISNULL(@varCustomerNumber,'') != '')
BEGIN
	
	SET @varLogMsg = 'Apply TCS Customer Number to all tables'

	UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSHeader		DO WHERE DO.mapJobsID = @intJobsID
	UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSDemo 		DO WHERE DO.mapJobsID = @intJobsID
	UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSCoverage 	DO WHERE DO.mapJobsID = @intJobsID
	UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSDeduction 	DO WHERE DO.mapJobsID = @intJobsID
	UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSFMLA1 		DO WHERE DO.mapJobsID = @intJobsID
	UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSFMLA2 		DO WHERE DO.mapJobsID = @intJobsID
	UPDATE DO SET CustomerNumber = @varCustomerNumber FROM DataOutTCSTrailer	DO WHERE DO.mapJobsID = @intJobsID

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		
	
END

/*************************************************************************
	Apply TCS Customer Name to header table if JobRegistry key exists
*************************************************************************/
IF(ISNULL(@varCustomerName,'') != '')
BEGIN
	
	SET @varLogMsg = 'Apply TCS Customer Name to header table'

	UPDATE DO SET CustomerName = @varCustomerName FROM DataOutTCSHeader DO WHERE DO.mapJobsID = @intJobsID

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		
	
END
			
/*************************************************************************
	Execute TCS Job Specific Logic
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' 
					+ CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)
					
SET  @varLog = 'Parameter list for sp_TCS_JobLogic :' + @varParamList
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 				


EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_TCS_JobLogic',  	
								@varParamList,
								@intError OUTPUT

IF(@intError > 1)  -- 1 is the error for job logic SP not specified
	BEGIN
		SET		@intError = 8
		GOTO	ERRORHANDLER
	END

IF(@intError = -1)
	BEGIN
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0
		RAISERROR('DEBUG HALT prior to execution of TCS JobLogic', 16, 1)
		RETURN
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed TCS Job Logic Stored Procedure'

/*************************************************************************
	BUSINESS RULES - TCS Formatting
*************************************************************************/
/*
SET @varLogMsg = 'Business Rules - TCS Master Formatting Complete - PreTrackChanges'

EXEC sp_br_TCS_MasterFormatting 	@intEmployersID, @intJobsID, @intLogLoadID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/		
		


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
