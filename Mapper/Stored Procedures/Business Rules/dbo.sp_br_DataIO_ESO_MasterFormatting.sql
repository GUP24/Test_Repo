CREATE PROCEDURE stage.sp_br_DataIO_ESO_MasterFormatting
		(
				@intClientID as int,
				@intJobID 		as int,
				@intJobRunLogID	as int
		)

AS

/******************************************************************
Purpose :   This Proc will execute all formatting logic for ESO standard interfaces

Inputs  :   ClientID
			JobID
			JobRunLogID
		
Returns :   None

Authors	:	Bobby Viall			03/10/2011	

History	:	

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varPreserveSSNDashes   varchar(200)
DECLARE @varESOBypassFormatting varchar(200)

SET @varStoredProc = 'sp_br_DataIO_ESO_MasterFormatting'


/**************************************************************************
	Bypass Master Formatting Registry Key Value
***************************************************************************/
EXEC sp_mapGetDBRegValue	@intClientID, @intJobID, 'ESO_Ignore_MasterFormatting', @varESOBypassFormatting OUTPUT


/*************************************************************************
	BUSINESS RULES - ESO Date Formatting
*************************************************************************/
SET @varLogMsg = 'Business Rules - ESO Date Formatting'

EXEC sp_br_DataIO_ESO_FormatDates 	@intClientID, @intJobID, 'DataIOESO', 101

EXEC sp_dp_LogDataProcessorState	@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	BUSINESS RULES - ESO Strip Delimiter from Fields
*************************************************************************/
IF 	ISNULL(@varESOBypassFormatting,0) = 0
	BEGIN
		SET @varLogMsg = 'Business Rules - ESO Field Delimiter Removal'

		EXEC sp_br_DataIO_ESO_StripDelimiter 	@intClientID, @intJobID, 'DataIOESO', ','
		
		EXEC sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	END


/*************************************************************************
	BUSINESS RULES - ESO Alpha to Upper case
*************************************************************************/
SET @varLogMsg = 'Business Rules - ESO Alpha to Upper case'

EXEC sp_br_DataIO_ESO_AlphaToUpper	@intClientID, @intJobID, 'DataIOESO', 'Alpha'

EXEC sp_dp_LogDataProcessorState	@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	BUSINESS RULES - ESO Volume to Whole Number
*************************************************************************/
SET @varLogMsg = 'Business Rules - ESO Volume to Whole Number'

EXEC sp_br_DataIO_ESO_VolumeToWholeNumber 	@intClientID, @intJobID, 'DataIOESO', 'Volume'

EXEC sp_dp_LogDataProcessorState			@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		

/*************************************************************************
	BUSINESS RULES - SSN W/O dashes If Registry value not present
*************************************************************************/
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ESO_PreserveSSNwDashes', @varPreserveSSNDashes OUTPUT				

IF 	ISNULL(@varPreserveSSNDashes,0) = 0
	BEGIN
		SET @varLogMsg = 'Business Rules - SSN W/O dashes'

		EXEC sp_br_DataIO_ReplaceField 		@intClientID, @intJobID,'DataIOESO', 'SSN', '-', ''
		
		EXEC sp_dp_LogDataProcessorState	@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	END
		

/*************************************************************************
	BUSINESS RULES - Country Logic
*************************************************************************/
SET @varLogMsg = 'Business Rules - Country Logic'

UPDATE	DO
SET		[Country] = 
			CASE
				WHEN [State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [State] = 'FC' THEN [Country]
				ELSE 'USA'
			END
FROM	DataIOESO AS DO
WHERE	DO.[mapJobID] 	= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState	@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at: ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
