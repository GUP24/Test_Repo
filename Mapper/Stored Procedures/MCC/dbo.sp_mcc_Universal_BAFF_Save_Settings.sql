CREATE PROCEDURE stage.sp_mcc_Universal_BAFF_Save_Settings 
					(	
				 	@intJobsID int,
					@intEmployerOverride int,
					@varFileName varchar(200)		= 'default.txt',
					@intBAFFVersion int 			= 11,
					@intFileTypesID int			= 4,
					@intDelimTypesID int			= 4,
					@intPlanYearMode tinyint		= 0,
					@varConsolidationMethod varchar(20)	= null,
					@intConsolidationPeriod int		= null,
					@dteScheduledDateTime datetime		= null,
					@varEmailAddress varchar(50)		= null,
					@varAdditionalEmailAddress varchar(50)	= null,
					@intNotifyFailure tinyint		= 0,
					@intQueueJob tinyint			= 0
					)

AS

/******************************************************************

History:	Nathan Johnson		10/25/2004	Created

Modified:	Richard W Collins	11/21/2005	Modified
			TD #362 - Added code to support BAFF 5.5 and 6.6
												
*******************************************************************/

/*
declare @intJobsID int,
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
	
select  @intJobsID 		= 559,
	@intEmployerOverride 	= 56,
	@varFileName 		= 'Sulfur_Springs_BAFF.txt',
	@intBAFFVersion 	= 11,
	@intFileTypesID 	= 4,
	@intDelimTypesID 	= 4,
	@intPlanYearMode 	= 0,
	@varConsolidationMethod = 'ConsolidatePlusDay',
	@intConsolidationPeriod = 30,
	@dteScheduledDateTime 	= getdate(),
	@varEmailAddress 	= 'ntjohnson@unumprovident.com',
	@varAdditionalEmailAddress = null,
	@intNotifyFailure	= 1,
	@intQueueJob		= 1
*/	

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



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


-- 1. queue job.
-- 2. grab the new queueID.
-- 3. update the UniversalBaffPrefsID table.


declare @varDate varchar(10),
	@varTime varchar(11),
	@intNewQueueID int
set 	@varDate = convert(varchar, @dteScheduledDateTime, 101)
set 	@varTime = convert(varchar, @dteScheduledDateTime, 108)

exec sp_insert_mapJobsQueue 	@intmapEmployersID 	= 1001,  
				@intmapJobsID 		= @intJobsID,  
				@cScheduledDate 	= @varDate,  
				@cScheduledTime		= @varTime,  
				@vcFrequency 		= 10,  
				@bitStatus 			= 1,  
				@bitReschedule 		= 0,  
				@intTablesID		= null,  
				@intNewQueueID  	= @intNewQueueID output


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


insert into UniversalBaffPrefs (
	mapJobsID,
	mapJobsQueueID,
	EmployerOverride,
	FileName,
	BAFFVersion,
	mapFileTypesID,
	mapDelimTypesID,
	NextYearMode,
	ConsolidationMethod,
	ConsolidationPeriod,
	EmailAddress,
	AdditionalEmailAddress,
	NotifyFailure
)
select  @intJobsID,
	@intNewQueueID,
	@intEmployerOverride,
	@varFileName,
	@intBAFFVersion,
	@intFileTypesID,
	@intDelimTypesID,
	@intPlanYearMode,
	@varConsolidationMethod,
	@intConsolidationPeriod,
	@varEmailAddress,
	@varAdditionalEmailAddress,
	@intNotifyFailure



IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END




RETURN @intNewQueueID



ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - Procedure cannot be called on this mapJobsID.'
			WHEN 2 THEN 'Error - There was a problem queueing the job.'
			WHEN 3 THEN 'Error - There was a problem saving the job preferences.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN -1

go
dba.stagetodbo
go
