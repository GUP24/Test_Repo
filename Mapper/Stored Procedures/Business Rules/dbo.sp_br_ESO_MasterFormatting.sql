CREATE PROCEDURE stage.sp_br_ESO_MasterFormatting
		(
				@intEmployersID as int,
				@intJobsID 		as int,
				@intLogLoadID	as int
				
		)

AS

/******************************************************************
Purpose :   This Proc will execute all formatting logic for ESO standard interfaces

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	05/27/2008	

History:	Anthony Bowman		11/11/2008
			TD #3167 -	Need to preserve the Dashes in the SSN.  Registry Key created to allow bypass.
			
			Anthony Bowman		12/01/2008
			TD #3168 -	Change RegistryKey value to ESO_PreserveSSNwDashes

			Anthony Bowman		12/12/2008
			TD #3167 -	Added Bypass Master Formatting Registry Key

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intLogLoadID 		int

	
	SET @intEmployersID 		= 10003
	SET @intJobsID 				= 1206
	SET @intLogLoadID			= -1


EXEC sp_br_ESO_MasterFormatting @intEmployersID, @intJobsID,  @intLogLoadID
*******************************************************************/


DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
DECLARE @varPreserveSSNDashes   varchar(200)
DECLARE @varESOBypassFormatting varchar(200)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intLogLoadID 		int
	
	
	SET @intEmployersID 		= 10003
	SET @intJobsID 				= 1206
	SET @intLogLoadID			= -1
	
*/

SET NOCOUNT ON



SET @varStoredProc = 'sp_br_ESO_MasterFormatting'

/**************************************************************************
Bypass Master Formatting Registry Key Value
***************************************************************************/
exec sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ESO_Ignore_MasterFormatting', @varESOBypassFormatting OUTPUT

/*************************************************************************
BUSINESS RULES - ESO Date Formatting
*************************************************************************/
SET @varLogMsg = 'Business Rules - ESO Date Formatting'

EXEC sp_br_ESO_FormatDates 	@intEmployersID, @intJobsID, 'DataOutESO', 101
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
BUSINESS RULES - ESO Strip Delimiter from Fields
*************************************************************************/
IF 	ISNULL(@varESOBypassFormatting,0) = 0
BEGIN
	SET @varLogMsg = 'Business Rules - ESO Field Delimiter Removal'

	EXEC sp_br_ESO_StripDelimiter 	@intEmployersID, @intJobsID, 'DataOutESO', ','
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
END	



/*************************************************************************
BUSINESS RULES - ESO Alpha to Upper case
*************************************************************************/

SET @varLogMsg = 'Business Rules - ESO Alpha to Upper case'

EXEC sp_br_ESO_AlphaToUpper 	@intEmployersID, @intJobsID, 'DataOutESO', 'Alpha'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
BUSINESS RULES - ESO Volume to Whole Number
*************************************************************************/

SET @varLogMsg = 'Business Rules - ESO Volume to Whole Number'

EXEC sp_br_ESO_VolumeToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'Volume'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		

/*************************************************************************
BUSINESS RULES - SSN W/O dashes If Registry value not present
*************************************************************************/

exec sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ESO_PreserveSSNwDashes', @varPreserveSSNDashes OUTPUT
				

IF 	ISNULL(@varPreserveSSNDashes,0) = 0
BEGIN
	SET @varLogMsg = 'Business Rules - SSN W/O dashes'

	EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID,'DataOutESO', 'SSN', '-', ''
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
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
FROM	DataOutESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	

SET NOCOUNT OFF



RETURN

go
dba.stagetodbo
go
