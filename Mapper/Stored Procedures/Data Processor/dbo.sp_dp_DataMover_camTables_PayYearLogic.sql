CREATE PROCEDURE stage.sp_dp_DataMover_camTables_PayYearLogic
								(
								@intCampusEmployersID as int, 
								@intJobsID 	as int,
								@intNextYearMode as int
								)


AS
/******************************************************************
Purpose :	This Procedure will perform the following functions:
				1.	Move data from NY tables in CY Tables for PayCycle and PayCalendar if we are running
					in NY Mode.

Inputs  :   EmployersID
			JobID
			NextYearMode
		
Returns :   None

Authors	:	Richard W Collins		05/22/2006

History:	Richard W Collins		02/19/2007 	Modified	TD #2156 (BAEDI) and ITG #48162
			Added condition to load next year data into cam tables only on outbound and ny job.

			Richard W Collins		12/10/2008	Modified	TD #3297 (BAEDI) and ITG #95144
			Added logic to keep both CY / NY data in PayCycle / PayCalendar data tables for NY jobs
			to allow sp_conversion_PayCycleID to find a match for NY BAFF Jobs
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intNextYearMode	int

SET			@intEmployersID = xx
SET			@intJobsID 		= xxx
SET			@intEmployersID = x


exec 		sp_dp_DataMover_camTables_PayYearLogic	@intEmployersID, @intJobsID 
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @bitInboundJob			bit
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intNextYearMode	int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intNextYearMode 	= x
*/

SET NOCOUNT ON

/*********************************************
	Check job direction
*********************************************/	

SELECT	@bitInboundJob = CASE WHEN [Direction] ='IN' THEN 1 ELSE 0 END
FROM	mapJobs
WHERE	[mapJobsID] = @intJobsID

/*********************************************
	Set camPayCycle and camPayCalendar to NY if we are in NYMode
	AND this is an Outbound Job.
*********************************************/	
	
if(@intNextYearMode = 1 AND @bitInboundJob = 0)
	BEGIN
		
			
		/*********************************************
			Set camPayCycle to NY if we are in NYMode
		*********************************************/	
	
		--TD #3297
		--DELETE FROM camPayCycle			
			
			INSERT INTO [camPayCycle] (
				[PayCycleID],
				[EmployersID],
				[PayCycleName],
				[NbOfPayChecks],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT	
				PC.[PayCycleID],
				PC.[EmployersID],
				PC.[PayCycleName],
				PC.[NbOfPayChecks],
				PC.[EmployerKey],
				PC.[DataChangeDate],
				PC.[AuditLogonID] 
			FROM camNextYearPayCycle PC
			

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 5
				GOTO ERRORHANDLER
		END

		/*********************************************
			Set camPayCalendar to NY if we are in NYMode
		*********************************************/	
	
		--TD #3297
		--DELETE FROM camPayCalendar		
					
			INSERT 	INTO [camPayCalendar] (
				[PayCalendarID],
				[PayCycleID],
				[PayrollSnapDate],
				[PayrollFeedDate],
				[PayYearDate],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT	DISTINCT
				PCAL.[PayCalendarID],
				PCAL.[PayCycleID],
				PCAL.[PayrollSnapDate],
				PCAL.[PayrollFeedDate],
				PCAL.[PayYearDate],
				PCAL.[EmployerKey],
				PCAL.[DataChangeDate],
				PCAL.[AuditLogonID] 
			FROM camNextYearPayCalendar PCAL
	

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 6
				GOTO ERRORHANDLER
			END
				
	END	
	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error transforming data into camEmployers45'
			WHEN 2 THEN 'Error updating PlanYearStartDates'
			WHEN 3 THEN 'Error Inserting camProducts from camNextYearProducts'
			WHEN 4 THEN 'Error Inserting camOptions from camNextYearOptions'
			WHEN 5 THEN 'Error Inserting camPayCycle from camNextYearPayCycle'
			WHEN 6 THEN 'Error Inserting camPayCalendar from camNextPayCalendar'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
