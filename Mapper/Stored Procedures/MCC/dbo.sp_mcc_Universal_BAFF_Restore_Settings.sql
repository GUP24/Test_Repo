SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_Universal_BAFF_Restore_Settings]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_Universal_BAFF_Restore_Settings]
GO

CREATE PROCEDURE [dbo].[sp_mcc_Universal_BAFF_Restore_Settings] 
					(	
				 	@intJobsID int
					)

AS

/******************************************************************

History:	Nathan Johnson		10/25/2004	Created

Modified:	Richard W Collins	11/21/2005	Modified
			TD #362 - Added code to support BAFF 5.5 and 6.6
												
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

declare @intJobsQueueID int,
	@intEmployerOverride int,
	@varFileName varchar(200),
	@intBAFFVersion int,
	@intFileTypesID int,
	@intDelimTypesID int,
	@intPlanYearMode tinyint,
	@varConsolidationMethod varchar(20),
	@intConsolidationPeriod int,
	@dteScheduledDateTime datetime,
	@varEmailAddress varchar(50),
	@varAdditionalEmailAddress varchar(50),
	@intNotifyFailure tinyint,
	@intQueueJob tinyint



-- Exit procedure if it is called for the wrong job.
-- Can add to the list as needed.

-- 559 BAFF 5.0
-- 795 BAFF 5.5
-- 796 BAFF 6.6

if @intJobsID not in (559, 795, 796)
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Grab the mapJobsQueueID for the run we're on right now.
select 	@intJobsQueueID = mapJobsQueueID
from 	mapJobsQueue
where 	mapJobsID = @intJobsID
and	Status = 5

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


-- Fill the variables for the updates to follow.
select	@intEmployerOverride 	= EmployerOverride,
	@varFileName 		= FileName,
	@intBAFFVersion 	= BAFFVersion,
	@intFileTypesID 	= mapFileTypesID,
	@intDelimTypesID 	= mapDelimTypesID,
	@intPlanYearMode 	= NextYearMode,
	@varConsolidationMethod = ConsolidationMethod,
	@intConsolidationPeriod = ConsolidationPeriod,
	@varEmailAddress 	= EmailAddress,
	@varAdditionalEmailAddress = AdditionalEmailAddress,
	@intNotifyFailure 	= NotifyFailure,
	@intQueueJob 		= QueueJob
from 	UniversalBaffPrefs u
where 	u.mapJobsID = @intJobsID
and	u.mapJobsQueueID = @intJobsQueueID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


-- Set NextYearMode
update mapJobsPrefs 
set NextYearMode = @intPlanYearMode
where mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END




-- Update FileCreator Settings
update mapFileCreator
set 
	[FileNamePrefix] 	= null,
	[FileName]	 	= @varFileName,
	[FileNameSuffix]	= null,
	[mapFileTypesID]	= @intFileTypesID,
	[mapDelimTypesID]	= @intDelimTypesID,
	[mapFileCreatorStandardID] = @intBAFFVersion
where mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END


-- Set the EmployerOverride key
if exists (select * from mapJobsRegistry where mapJobsID = @intJobsID
		and KeyValue = 'EmployerOverride')
	update mapJobsRegistry 
	set [Value] = @intEmployerOverride
	where mapJobsID = @intJobsID
	and KeyValue = 'EmployerOverride'
else
	insert into mapJobsRegistry
		select 1001, @intJobsID, 'EmployerOverride', @intEmployerOverride
IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END


-- Set the Consolidation method
delete from mapJobsRegistry 
where mapJobsID = @intJobsID
and KeyValue like 'Consolidate%'

if isnull(@varConsolidationMethod, '') != ''
	insert into mapJobsRegistry
		select 1001, @intJobsID, @varConsolidationMethod, @intConsolidationPeriod

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END


-- Set the email notification address for the job. 
delete from mapJobsEmailTo where mapJobsID = @intJobsID

if IsNull(@varEmailAddress, '') != ''
begin
	insert into mapJobsEmailTo
		select @intJobsID, 1, @varEmailAddress, 1
	if @intNotifyFailure = 1
		insert into mapJobsEmailTo
			select @intJobsID, 2, @varEmailAddress, 1
end

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END


if IsNull(@varAdditionalEmailAddress, '') != ''
begin
	insert into mapJobsEmailTo
		select @intJobsID, 1, @varAdditionalEmailAddress, 1
	if @intNotifyFailure = 1
		insert into mapJobsEmailTo
			select @intJobsID, 2, @varAdditionalEmailAddress, 1
end

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - Procedure cannot be called on this mapJobsID.'
			WHEN 2 THEN 'Error - There was a problem selecting mapJobsQueueID.'
			WHEN 3 THEN 'Error - There was a problem updating the prefs variables.'
			WHEN 4 THEN 'Error - There was a problem setting the PlanYearMode.'
			WHEN 5 THEN 'Error - There was a problem setting the FileCreator prefs.'
			WHEN 6 THEN 'Error - There was a problem setting the EmployerOverride key.'
			WHEN 7 THEN 'Error - There was a problem setting the Consolidation method.'
			WHEN 8 THEN 'Error - There was a problem setting the email notification.'
			WHEN 9 THEN 'Error - There was a problem setting the additional email.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


