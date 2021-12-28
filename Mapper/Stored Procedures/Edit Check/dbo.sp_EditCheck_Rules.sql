CREATE PROCEDURE stage.sp_EditCheck_Rules	
		(
				@intEmployersID 	AS int,
				@intJobsID 			AS int,
				@intLogLoadID		AS int,
				@varTableName		AS varchar(50),
				@intLogDetail		AS int = 0
				
		)

AS



/******************************************************************
Purpose :	This Proc will perform standard Edit Check Rules for a given
			Employer, Job and Table 

Inputs  :   EmployersID
			JobID
			LogLoadID
			TableName
			LogDetail - Sets Detail Level on DPM Logging for final logging step.
		
Returns :   None

Authors	:	Richard W Collins		05/31/2006

History:	
				
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intLogLoadID			int
	DECLARE @varTableName			varchar(50)
	DECLARE @intLogDetail			int

	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intLogLoadID 		= -1
	SET 	@varTableName 		= 'BaffIn?????'
	SET		@intLogDetail		= 0
	
exec [sp_EditCheck_Rules]	@intEmployersID, @intJobsID, intLogLoadID, @varTableName	
*******************************************************************/

SET NOCOUNT ON 

DECLARE @iRuleID				int

DECLARE @varFieldName 			varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @intRecordCount 		int
DECLARE @intTotalRecords 		int

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

/*
DECLARE	@dtStartDate			datetime
DECLARE	@varSPName				varchar(100)
DECLARE	@varProcessBlock		varchar(255)

SELECT @varSPName = OBJECT_NAME(@@PROCID)


*/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intLogLoadID		int
	DECLARE @varTableName		varchar(50)
	DECLARE @intLogDetail		int
	
	
	SET 	@intEmployersID 	= 	xx	
	SET 	@intJobsID 			= 	xxx	
	SET		@intLogLoadID		=	-1
	SET		@varTableName		= 	'BaffIn?????'
	SET		@intLogDetail		=	0
	
*/

SET @varStoredProc = 'sp_EditCheck_Rules'


/*************************************************************************
	Create Temp table to hold all rules to be applied to this table
*************************************************************************/
CREATE TABLE #MFF
	(
		RecordID 	int  Identity(1,1) 	NOT NULL,
		FieldName  	varchar(100) 		NULL,
		RuleID		int 				NULL
	)
	SET @varLogMsg = 'Create #MFF ' + @varTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1




/*************************************************************************
	Load Temp Table with Field Names / RuleIDs
*************************************************************************/

INSERT INTO #MFF (FieldName, RuleID)
	SELECT	DISTINCT
			a.FieldName, 
			d.mapRulesID
	FROM	mapFieldFormats a
		inner join mapTables b
			on b.TableName = @varTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

	SET @varLogMsg = 'Load #MFF ' + @varTableName
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
-- Get record count of all rules for all fields
SELECT @intTotalRecords = Count(*) 
FROM #MFF

	SET @varLogMsg = 'Total Rules = ' + Cast(@intTotalRecords as varchar)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
SET @intRecordCount = 0

SET @varLogMsg = @varTableName + ' Rules'

-- Loop through each record and check rule per field
WHILE (@intRecordCount < @intTotalRecords)
	BEGIN
	
		SET @intRecordCount = @intRecordCount + 1
		
		SELECT 	@varFieldName = FieldName,
				@iRuleID = RuleID
		FROM	#MFF
		WHERE	RecordID = @intRecordCount
		
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck 			@intJobsID, @varTableName, @varFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @varTableName, @varFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @varTableName, @varFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @varTableName, @varFieldName

	END

DROP TABLE #MFF


						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, @intLogDetail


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
