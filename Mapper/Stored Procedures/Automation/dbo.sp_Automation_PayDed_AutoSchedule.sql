CREATE PROCEDURE [STAGE].[sp_Automation_PayDed_AutoSchedule]
	(
		@intJobID int,
		@intClientID int
	)

AS

/******************************************************************
Purpose :   This Proc will schedule active PayDed jobs
			
Inputs  :   Job ID
			Client ID
		
Returns :   None

Authors	:	Bobby Viall		03/04/2013	

History	:

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(800)
DECLARE	@varSPName		varchar(255)
DECLARE @varLogMsg		varchar(255)
DECLARE @intJobLogID	int
DECLARE @vcRegValue		varchar(255)

DECLARE @dteBillDate	smalldatetime
DECLARE @dteSendDate	smalldatetime
DECLARE @varSendDate	varchar(10)
DECLARE @intDayOfWeek	int

DECLARE @recordCount	int
DECLARE @recordPosition	int
DECLARE @intPDJobID		int
DECLARE @intBillingDay	int
DECLARE @intTablesID	int

BEGIN TRY
	-- Get Job Log ID
	SET	@varLogMsg = 'Get Job Log ID'
	
	EXEC sp_mapGetDBRegValue	@intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

	SET @intJobLogID = @vcRegValue

	EXEC sp_dp_LogDataProcessorState @intPDJobID, @intJobLogID, 0, @varSPName, @varLogMsg


	SET	@varLogMsg = 'Get PayDed jobs'

	CREATE TABLE #tmpJobs(recordPosition int identity(1,1), intPDJobID int, intBillingDay int, intTablesID int)
	
	-- Get PayDed jobs to schedule
	INSERT INTO #tmpJobs(intPDJobID, intBillingDay, intTablesID)
		SELECT	DISTINCT mj.mapJobsID, pc.BillDay, jq.TablesID
		FROM	mapJobs mj
		INNER JOIN mapJobsQueue jq
			ON	mj.mapJobsID			= jq.mapJobsID
			AND	mj.ActiveJob			= 1
			AND	mj.mapInterfaceTypeID	= 17
			AND	jq.TablesID				> 0
		INNER JOIN mapJobPAYDEDConfig pc
			ON	mj.mapJobsID			= pc.mapJobID
			And	pc.BillDay Is Not Null

	EXEC sp_dp_LogDataProcessorState @intPDJobID, @intJobLogID, 0, @varSPName, @varLogMsg

	SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tmpJobs

	WHILE (@recordPosition <= @recordCount)
		BEGIN
			SELECT	@intPDJobID		= intPDJobID,
					@intBillingDay	= intBillingDay,
					@intTablesID	= intTablesID
			FROM	#tmpJobs
			WHERE	recordPosition = @recordPosition

			-- Get BillDate
			SET	@dteBillDate	= CAST(CAST(Month(GETDATE()) AS varchar) + '/' 
								+ CAST(@intBillingDay AS varchar) + '/' 
								+ CAST(Year(DateAdd(m, 1, GETDATE())) AS varchar) AS smalldatetime)

			SET	@intDayOfWeek	= DATEPART(dw, @dteBillDate)

			-- Calculate SendDate
			SET	@dteSendDate	= CASE @intDayOfWeek
									WHEN 1 THEN DateAdd(d, 2, @dteBillDate)		-- When BillDate is Sunday set SendDate to Tuesday
									WHEN 6 THEN DateAdd(d, 3, @dteBillDate)		-- When BillDate is Friday set SendDate to Monday
									WHEN 7 THEN DateAdd(d, 3, @dteBillDate)		-- When BillDate is Saturday set SendDate to Tuesday
									ELSE DateAdd(d, 1,@dteBillDate)				-- When BillDate is NOT a Fri, Sat, or Sun set SendDate to next day
								END							

			SET	@varSendDate	= CAST(Month(@dteSendDate) AS varchar) + '/' + CAST(Day(@dteSendDate) AS varchar) + '/' + CAST(Year(@dteSendDate) AS varchar)

			-- If SendDate doesn't exist in mapJobsSendDate, add it
			IF NOT EXISTS(SELECT * FROM mapJobsSendDate WHERE TablesID = @intTablesID AND SendDate = @varSendDate)
				BEGIN
					SET	@varLogMsg = 'INSERT INTO mapJobsSendDate'
					
					INSERT INTO mapJobsSendDate
							(TablesID, SendDate, SendFlag)
					SELECT	@intTablesID, @varSendDate, 1
					
					EXEC sp_dp_LogDataProcessorState @intPDJobID, @intJobLogID, 0, @varSPName, @varLogMsg
				END			

			SET	@recordPosition = @recordPosition + 1
		END

	DROP TABLE #tmpJobs

END TRY

BEGIN CATCH
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH
GO
EXEC DBA.StageToDBO
GO