   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Plane_JMC_C04_American_Benefits_FSA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Plane_JMC_C04_American_Benefits_FSA]
GO

CREATE PROCEDURE [dbo].[sp_Interface_Plane_JMC_C04_American_Benefits_FSA]
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will do a change analysis on plane.biz data
			returns for JMC American Benefits FSA.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				11/27/2007	Created

History:	
			

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 10004
SET		@intJobsID 		= 1049

exec 	dbo.sp_Interface_Plane_JMC_C04_American_Benefits_FSA 	@intEmployersID, 
														@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @varLogMsg				varchar(200)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 10002
	SET 	@intJobsID 			= 1148
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END




/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_dt_BAFFIN_DATAOUTSINGLE		@intEmployersID, 
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		ADDITIONAL CONVERSION
*************************************************************************/

DECLARE @intPersonsCount as int
DECLARE @intPersonsTotal as int
DECLARE @intDepenendentsCount as int
DECLARE @intDepenendentsTotal as int
DECLARE @intPersonsID as int
DECLARE @intDependentsID as int
DECLARE @intMaxSuffixID as int


SET @intPersonsCount = 0
SET @intPersonsTotal = 0

/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlaneJMCC04FSA', 'RegionEffectiveDate',			1
*/
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutPlaneJMCC04FSA', 'SSN', '-', '', 0
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutPlaneJMCC04FSA', 'AnnualPledge', '.', '', 0
--EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPlaneJMCC04FSA', 'DependentSSN'


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
/*
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0
*/		
		
		EXEC sp_Change_Mark_New_Records_For_Table	@intEmployersID, 
													@intJobsID, 
													@varTableName		= 'DataOutPlaneJMCC04FSA',
													@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') 	= 	ISNULL(B.[ProductBAFFCode], '''') ',
													@intAddBackTerm		= 0,
													@intAddBackChange	= 0

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 8
				GOTO ERRORHANDLER
			END
	
	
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
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

