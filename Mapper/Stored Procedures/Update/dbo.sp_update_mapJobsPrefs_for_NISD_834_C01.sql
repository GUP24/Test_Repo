CREATE procedure stage.sp_update_mapJobsPrefs_for_NISD_834_C01 
				(	
				@intEmployersID AS int, 
				@intJobsID 	AS int
				)

AS

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


-- Find 'Today' and 'First Wednesday'.
declare @today datetime,
	@offset int,
	@firstDay datetime,
	@firstWed datetime
set @today = dateadd(dd, datediff(dd, 0, getdate()), 0)
set @firstDay = cast(left(convert(varchar, @today, 112), 6) + '01' as datetime)
set @offset = 
	case datepart(dw, @firstDay)
		when 1 then 3
		when 2 then 2
		when 3 then 1
		when 4 then 0
		when 5 then 6
		when 6 then 5
		when 7 then 4 end
set @firstWed = dateadd(dd, @offset, @firstDay)

/*
Update mapjobsprefs
set AuditMode = 
 	case 	when @today = @firstWed	then '1'
		else '0'
	end	
where mapJobsID = @intJobsID
*/

if @today = @firstWed
begin
	UPDATE	mapJobsPrefs
	SET	AuditMode = 1,
		TestMode = 1
	WHERE	mapJobsID = @intJobsID

	UPDATE	mapFileCreator
	SET	FileNamePrefix = 'NISD_audit_'
	WHERE	mapJobsID = @intJobsID
end
else
begin
	UPDATE	mapJobsPrefs
	SET	AuditMode = 0,
		TestMode = 0
	WHERE	mapJobsID = @intJobsID

	UPDATE	mapFileCreator
	SET	FileNamePrefix = 'NISD_change_'
	WHERE	mapJobsID = @intJobsID
end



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
			WHEN 1 THEN 'Error There was a Problem Setting the NISD C01 Prefs.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
