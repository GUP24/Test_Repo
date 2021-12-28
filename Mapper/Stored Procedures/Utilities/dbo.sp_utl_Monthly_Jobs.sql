/****** Object:  Stored Procedure dbo.sp_utl_Monthly_Jobs    Script Date: 8/4/2005 10:28:55 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[sp_utl_Monthly_Jobs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_utl_Monthly_Jobs]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure [dbo].[sp_utl_Monthly_Jobs]    Script Date: 8/4/2005 10:28:55 AM ******/



CREATE PROCEDURE [dbo].[sp_utl_Monthly_Jobs]
	(
		@dtStartDate	datetime	=	NULL,
		@dtEndDate		datetime	=	NULL
	)

AS


/******************************************************************
Purpose :	Returns all jobs queue for current month

Inputs  :   @dtStartDate
			@dtEndDate
		
Authors	:	Thuy Bui         08/11/2005

History:	

Notes:		If either start date or end date is null, this sp will report
			all jobs for this month.

exec 	sp_utl_Monthly_Jobs
*******************************************************************/

SET NOCOUNT ON




/*
DECLARE	@dtStartDate	datetime
DECLARE	@dtEndDate		datetime

SET		@dtStartDate	= NULL
SET		@dtEndDate		= NULL
*/


DECLARE	@dtToday		datetime


IF @dtStartDate IS NULL OR @dtEndDate IS NULL
	BEGIN
		SET @dtToday = ISNULL(@dtToday, GETDATE())

		SET	@dtToday = DATEADD(m, 1, @dtToday)

		SET	@dtEndDate = DATEADD(d,
												-1,
												CAST(
														CAST(MONTH(@dtToday) AS varchar) +
														'/01/' +
														CAST(YEAR(@dtToday) AS varchar)
														AS datetime
													)
												)
		SET	@dtStartDate = DATEADD(m,
												-1,
												CAST(
														CAST(MONTH(@dtToday) AS varchar) +
														'/01/' +
														CAST(YEAR(@dtToday) AS varchar)
														AS datetime
													)
												)
	END
	

create table #JobQueue
		(
		mapEmployersID			int,
		EmployerName			varchar(50),
		mapJobsID				int,
		JobName					varchar(50),
		ScheduledDate			datetime,
		ScheduledTime			datetime,
		mapJobsFrequencyTypeID	int,
		FrequencyType			varchar(50),
		Status					int,
		TablesID				int,
		ScheduledTable			varchar(50)
		)


INSERT	INTO #JobQueue
		(
		mapEmployersID			,
		EmployerName			,
		mapJobsID				,
		JobName					,
		ScheduledDate			,
		ScheduledTime			,
		mapJobsFrequencyTypeID	,
		FrequencyType			,
		Status					,
		TablesID				,
		ScheduledTable			
		)
SELECT	
		DISTINCT
		e.[mapEmployersID],
		e.[EmployerName],
		jq.[mapJobsID],
		j.[JobName],
		CAST(jq.[ScheduledDate] AS datetime),
		CAST(jq.[ScheduledTime] AS datetime),
		jq.[mapJobsFrequencyTypeID],
		ft.[Description],
		jq.[Status],
		jq.[TablesID],
		st.[Description]
FROM	mapJobsQueue AS jq
		INNER JOIN mapJobs AS j					ON	j.[mapJobsID] = jq.[mapJobsID]
												AND	j.[ActiveJob] = 1
												AND	CAST(jq.[ScheduledDate] AS datetime) BETWEEN @dtStartDate AND @dtEndDate
		INNER JOIN mapEmployers AS e			ON	e.[mapEmployersID]	=	j.[mapEmployersID]
		INNER JOIN mapJobsFrequencyType AS ft	ON	ft.[mapJobsFrequencyTypeID]	=	jq.[mapJobsFrequencyTypeID]
		INNER JOIN mapScheduleTables AS st		ON	st.[TablesID]	=	jq.[TablesID]
WHERE	jq.[Status] IN (0, 1)
ORDER BY
		CAST(jq.[ScheduledDate] AS datetime),
		CAST(jq.[ScheduledTime] AS datetime),
		e.[mapEmployersID],
		jq.[mapJobsID]
		

DECLARE Csr CURSOR FOR

SELECT 	DISTINCT
		mapEmployersID			,
		EmployerName			,
		mapJobsID				,
		JobName					,
		ScheduledDate			,
		ScheduledTime			,
		mapJobsFrequencyTypeID	,
		FrequencyType			,
		Status					,
		TablesID				,
		ScheduledTable			
FROM	#JobQueue
WHERE   [Status] = 1

DECLARE
		@imapEmployersID			int,
		@vcEmployerName				varchar(50),
		@imapJobsID					int,
		@vcJobName					varchar(50),
		@dtScheduledDate			datetime,
		@dtScheduledTime			datetime,
		@imapJobsFrequencyTypeID	int,
		@vcFrequencyType			varchar(50),
		@iStatus					int,
		@iTablesID					int,
		@vcScheduledTable			varchar(50)
		

DECLARE	@dtCurrentScheduleDate		datetime		
DECLARE	@blnGood					bit


OPEN Csr

FETCH NEXT FROM Csr INTO 
		@imapEmployersID			,
		@vcEmployerName				,
		@imapJobsID					,
		@vcJobName					,
		@dtScheduledDate			,
		@dtScheduledTime			,
		@imapJobsFrequencyTypeID	,
		@vcFrequencyType			,
		@iStatus					,
		@iTablesID					,
		@vcScheduledTable			

WHILE (@@fetch_status <> -1)
	BEGIN
		IF (@@FETCH_STATUS <> -2)

		BEGIN
			SET @dtCurrentScheduleDate = @dtScheduledDate
			SET	@iTablesID = ISNULL(@iTablesID, 0)

			WHILE @dtCurrentScheduleDate < @dtEndDate
				BEGIN
					-- Set up next occurence
					SELECT	@dtCurrentScheduleDate = 
								CASE
									WHEN @iTablesID = 0 THEN
										CASE
											--	Daily
											WHEN @imapJobsFrequencyTypeID = 2	THEN DATEADD(Day, 1, @dtCurrentScheduleDate)
											--	Weekly
											WHEN @imapJobsFrequencyTypeID = 3	THEN DATEADD(Day, 7, @dtCurrentScheduleDate)
											--	Bi-Weekly, occurring every two weeks 
											WHEN @imapJobsFrequencyTypeID = 4	THEN DATEADD(Day, 14, @dtCurrentScheduleDate)		
											--	Monthly
											WHEN @imapJobsFrequencyTypeID = 5	THEN DATEADD(Month, 1, @dtCurrentScheduleDate)
											--	Bi-Monthly, occurring twice a month 
											WHEN @imapJobsFrequencyTypeID = 6	THEN DATEADD(Day, 15, @dtCurrentScheduleDate)
											--	Quarterly
											WHEN @imapJobsFrequencyTypeID = 7	THEN DATEADD(Month, 3, @dtCurrentScheduleDate)
											--	Semi-Annual
											WHEN @imapJobsFrequencyTypeID = 8	THEN DATEADD(Month, 6, @dtCurrentScheduleDate)
											--	Annual
											WHEN @imapJobsFrequencyTypeID = 9	THEN DATEADD(Year, 1, @dtCurrentScheduleDate)
											--	Weekday
											WHEN @imapJobsFrequencyTypeID = 11	THEN DATEADD(Day, 1, @dtCurrentScheduleDate)
											--	MWF
											WHEN @imapJobsFrequencyTypeID = 12	THEN DATEADD(Day, 1, @dtCurrentScheduleDate)
											ELSE @dtCurrentScheduleDate
										END
									ELSE
										(
											SELECT	TOP 1 
													CAST([SendDate] AS datetime)
											FROM	mapJobsSendDate
											WHERE	TablesID = @iTablesID
											AND		CAST([SendDate] AS datetime) > @dtCurrentScheduleDate
											ORDER BY
													CAST([SendDate] AS datetime) ASC
										)
								END


					SET @blnGood = 1
					
					--	Weekday
					IF @imapJobsFrequencyTypeID = 11
						BEGIN
							IF DATEPART(dw, @dtCurrentScheduleDate) = 1 OR DATEPART(dw, @dtCurrentScheduleDate) = 7
								SET @blnGood = 0
						END
					ELSE
						--	MWF
						IF @imapJobsFrequencyTypeID = 12
							BEGIN
								IF DATEPART(dw, @dtCurrentScheduleDate) IN (1, 3, 5, 7)
									SET @blnGood = 0
							END
					
					IF @blnGood = 1
						BEGIN
							IF @dtCurrentScheduleDate < @dtEndDate
								BEGIN
									-- PRINT 	@vcEmployerName + ', ' + @vcJobName + ', ' + CAST(@dtCurrentScheduleDate AS varchar)


									INSERT	INTO #JobQueue
											(
											mapEmployersID			,
											EmployerName			,
											mapJobsID				,
											JobName					,
											ScheduledDate			,
											ScheduledTime			,
											mapJobsFrequencyTypeID	,
											FrequencyType			,
											Status					,
											TablesID				,
											ScheduledTable			
											)
									SELECT
											@imapEmployersID			,
											@vcEmployerName				,
											@imapJobsID					,
											@vcJobName					,
											@dtCurrentScheduleDate		,
											@dtScheduledTime			,
											@imapJobsFrequencyTypeID	,
											@vcFrequencyType			,
											1							,
											@iTablesID					,
											@vcScheduledTable			
								END
						END
				END
		END

		FETCH NEXT FROM Csr INTO 
				@imapEmployersID			,
				@vcEmployerName				,
				@imapJobsID					,
				@vcJobName					,
				@dtScheduledDate			,
				@dtScheduledTime			,
				@imapJobsFrequencyTypeID	,
				@vcFrequencyType			,
				@iStatus					,
				@iTablesID					,
				@vcScheduledTable			

	END


CLOSE Csr
DEALLOCATE Csr


/*
SELECT	*
FROM	#JobQueue
WHERE	[Status] = 0
ORDER BY
		CAST([ScheduledDate] AS datetime),
		CAST([ScheduledTime] AS datetime),
		[mapEmployersID],
		[mapJobsID]


SELECT	*
FROM	#JobQueue
WHERE	[Status] = 1
ORDER BY
		CAST([ScheduledDate] AS datetime),
		CAST([ScheduledTime] AS datetime),
		[mapEmployersID],
		[mapJobsID]
*/


/******************************************************************
		Print Report
*******************************************************************/
-- Processed jobs
SET	@dtCurrentScheduleDate = @dtStartDate

WHILE @dtCurrentScheduleDate <= CONVERT(varchar, GETDATE(), 101)
	BEGIN
		-- Print Header
		SELECT	'Jobs Processed on ' + DATENAME(dw, @dtCurrentScheduleDate) + ', (' + CONVERT(varchar, @dtCurrentScheduleDate, 101) + ')'
		
		-- DateTime            Status    Employers                      Job     
		SELECT	
				'DateTime' 	= 	CONVERT(varchar, [ScheduledDate], 101) + ' ' + CONVERT(varchar, [ScheduledTime], 108),
				'Status'	=	'Processed',
				'Employer'	=	CAST([mapEmployersID] AS varchar) + ' ' + [EmployerName],
				'Job'		=	CAST([mapJobsID] AS varchar) + ' ' + [JobName]
		FROM	#JobQueue
		WHERE	[Status] = 0
		AND		[ScheduledDate]	= @dtCurrentScheduleDate
		ORDER BY
				CAST([ScheduledDate] AS datetime),
				CAST([ScheduledTime] AS datetime),
				[mapEmployersID],
				[mapJobsID]
		

		-- Increment date by 1 day
		SET	@dtCurrentScheduleDate = DATEADD(Day, 1, @dtCurrentScheduleDate)
	END


-- Schedule jobs
SET	@dtCurrentScheduleDate = CONVERT(varchar, GETDATE(), 101)

WHILE @dtCurrentScheduleDate <= @dtEndDate
	BEGIN
		-- Print Header
		SELECT	'Jobs Schedule on ' + DATENAME(dw, @dtCurrentScheduleDate) + ', (' + CONVERT(varchar, @dtCurrentScheduleDate, 101) + ')'
		
		-- DateTime            Status    Employers                      Job     
		SELECT	
				'DateTime' 	= 	CONVERT(varchar, [ScheduledDate], 101) + ' ' + CONVERT(varchar, [ScheduledTime], 108),
				'Status'	=	'Processed',
				'Employer'	=	CAST([mapEmployersID] AS varchar) + ' ' + [EmployerName],
				'Job'		=	CAST([mapJobsID] AS varchar) + ' ' + [JobName]
		FROM	#JobQueue
		WHERE	[Status] = 1
		AND		[ScheduledDate]	= @dtCurrentScheduleDate
		ORDER BY
				CAST([ScheduledDate] AS datetime),
				CAST([ScheduledTime] AS datetime),
				[mapEmployersID],
				[mapJobsID]
		
		
		-- Increment date by 1 day
		SET	@dtCurrentScheduleDate = DATEADD(Day, 1, @dtCurrentScheduleDate)
	END


DROP TABLE #JobQueue

GO

SET QUOTED_IDENTIFIER OFF 
GO

SET ANSI_NULLS ON 
GO

