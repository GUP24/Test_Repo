CREATE PROCEDURE stage.sp_mcc_Universal_BAFF_Pending_Jobs 
					(	
				 	@intJobsID int
					)

AS

/******************************************************************

History:	Nathan Johnson		10/25/2004	Created
												
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


select 	'Client' = e.EmployerName, 
	'File Name' = u.FileName, 
	'BAFF Version' = case u.BAFFVersion when 11 then 'BAFF 5.0 (S)'
						when 10 then 'BAFF 5.0 (H)'
						else null end, 
	'File Type' = ft.FileType, 
	'Delimiter' = case when u.MapFileTypesID = 4 then dt.DelimiterName else null end,
	'Plan Year' = case u.NextYearMode when 0 then 'CY' else 'NY' end,
	'Consolidation' = case when u.ConsolidationMethod is null then '(none)'
				when u.ConsolidationMethod = 'ConsolidatePlusMonth'  
					then cast(u.ConsolidationPeriod as varchar) + ' Month(s)'
				when u.ConsolidationMethod = 'ConsolidatePlusDay'  
					then cast(u.ConsolidationPeriod as varchar) + ' Day(s)'
				end,
	q.ScheduledDate,
	q.ScheduledTime
from UniversalBaffPrefs u
join mapEmployers e on u.EmployerOverride = e.mapEmployersID
join mapJobsQueue q on u.mapJobsQueueID = q.mapJobsQueueID
join mapFileTypes ft on u.mapFileTypesID = ft.mapFileTypesID
join mapDelimTypes dt on u.mapDelimTypesID = dt.mapDelimTypesID
where u.mapJobsID = @intJobsID
and q.status in (1,5)
order by cast(q.scheduleddate as datetime),
	cast(q.scheduledtime as datetime)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END




RETURN



ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
