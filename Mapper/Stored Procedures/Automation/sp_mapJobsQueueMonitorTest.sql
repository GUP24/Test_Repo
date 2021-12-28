CREATE Procedure [dbo].[sp_mapJobsQueueMonitorTest]    
/*    
Purpose:  This proc will produce a list of jobs waiting in the job queue for longer than    
   the time specified by max_delay_time set under the 'Job Registry' tab in mapper    
Returns:    None    
Authors: Ian Kenna			23/07/2012    
History: Jeremy Gannaway	07/20/2013
		 -Added code to prevent selecting jobs where new mapJobsQueue.Hold column is 1		 
		 Jeremy Gannaway	12/02/2013		QC# 191540
		 -Removed hardcoded statuses of 1 and 10
Notes:    
    
DECLARE @intClientID int    
DECLARE @intJobID int    
    
SET @intClientID = 0000    
SET @intJobID = 2283    
*/
(    
	@intClientID as int,    
	@intJobID as int    
)    
As

DECLARE @varMessage varchar(2000)    
DECLARE @varSPName varchar(100)    
DECLARE @delayed_jobs_list varchar(8000)   --the list of jobs which have been delayed   
DECLARE @intMinutesAlert int    --min number of minutes a job must be delayed before being added to the list
DECLARE @map_job_id_column varchar(100)    
DECLARE @sch_start_time varchar(100)    
DECLARE @sch_start_date varchar(100)
DECLARE @strRegValue varchar(255)                                           
DECLARE @map_jobs_queue_id varchar(100)
Declare @JobName Varchar(100)
Declare @EmployerName Varchar(100)

SET @delayed_jobs_list = ''                                                    
Exec sp_mapGetDBRegValue @intClientID,@intJobID,'max_delay_in_minutes',@strRegValue OUTPUT
Set  @intMinutesAlert = @strRegValue --get number of minutes from value in 'Job Registry' table in mapper                                                     
 
BEGIN TRY    
	--ensure emailing is set to off,turn on later if delayed jobs are found  
	UPDATE mapJobsEmailTo    
	SET[Active]=0    
	FROM [mapJobsEmailTo]    
	WHERE mapJobsID=@intJobID AND [eeEmailTypesID]=1
	--if a delayed job has been found in the queue,add some of its details to a list

	DECLARE business_rule_cursor1 CURSOR FAST_FORWARD FOR    
	 SELECT
	   Q.[mapJobsID],
	   E.EmployerName,        
	   J.JobName,        
	   Convert (VarChar,cAST (Q.[ScheduledDate] + ' ' + Q.[ScheduledTime] As DateTime))
	 FROM  [mapJobsQueue] Q    
	 inner join mapjobs J ON Q.mapJobsID = J.mapJobsID      
	 inner join mapEmployers E ON E.mapEmployersId = J.mapEmployersID      
	 WHERE Status IN(SELECT JobTriggerStatus FROM mapQueueMonitor WHERE Active = 1)  
	  AND GETDATE() >= DATEADD(MINUTE,@intMinutesAlert,CAST([ScheduledDate]+' '+[ScheduledTime] AS DATETIME))   
	  AND J.ActiveJob=1   
	  AND ISNULL(Q.WaitingOnEvent, 0) !=1  
	  AND Q.Hold = 0 
	  Order By cast (Q.[ScheduledDate] + ' ' + Q.[ScheduledTime] As Datetime)
    
	OPEN business_rule_cursor1    --populate the cursor    
	FETCH NEXT FROM business_rule_cursor1 into @map_job_id_column, @EmployerName, @JobName, @sch_start_date     --return row from result set
	WHILE @@FETCH_STATUS=0    
	BEGIN    
		  SELECT @delayed_jobs_list=@delayed_jobs_list 
		  + '<tr>'
		  + '<td>' + @EmployerName + '</td>'
		  + '<td>' + @JobName + ' ('+ @map_job_id_column + ')</td>'
		  + '<td>' + ISNULL(@sch_start_date,'') + '</td></tr>'
		  FETCH NEXT FROM business_rule_cursor1 into @map_job_id_column,@EmployerName, @JobName, @sch_start_date   
	END    
	CLOSE  business_rule_cursor1    
	DEALLOCATE business_rule_cursor1    
          
	IF @delayed_jobs_list != ''
	BEGIN
		--set emailing to active so we can send the list of delayed jobs
		UPDATE mapJobsEmailTo    
		SET[Active] = 1    
		FROM [mapJobsEmailTo]    
		WHERE mapJobsID = @intJobID AND [eeEmailTypesID] = 1    
		--now create the content of the email and include the list of delayed jobs.
		UPDATE [mapJobsEmailBody]    
		SET[Content] = '<html><body> The following jobs have been in the queue for more than '+ CAST(@intMinutesAlert AS VARCHAR)+' minutes:</p>'+
					  '<Table><th>Employer Name </th><th>JobName</th><th>Scheduled Date</th>' 
					  +@delayed_jobs_list
					  + '</Table> </body> </html>'
		FROM [mapJobsEmailBody]      
		WHERE [emailBodyID] = 24       
	END 
END TRY          
          
BEGIN CATCH    
	--Get the SP Name              
	SELECT @varSPName = OBJECT_NAME(@@PROCID)                     
	-- Store the Error Message in the var                                                
	SELECT @varMessage = 'Error Number is' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is ' +         
	ERROR_MESSAGE() + ';Error At Line' + Cast(ERROR_LINE()  as varchar)          
	--This will Raise the Error with the SP Name  Error Message Set Above          
	SET @varMessage = @varSPName + '  ' + ISNULL(@varMessage,'')          
	RAISERROR(@varMessage, 16, 1)          
END CATCH

go
dba.stagetodbo
go
