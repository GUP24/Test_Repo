CREATE PROCEDURE stage.sp_get_BAFF_CampusConfigTables_66
		(
		@intEmployersID 		as int, 
		@intJobsID 				as int,
		@varLSPrefix 			as varchar(500),
		@intCampusEmployersID	as int OUTPUT
		)
AS
/******************************************************************
Purpose :	This Proc will 
Inputs  :   EmployersID
			JobID
		
Returns :   None
Authors	:	Christopher Richards		$Date
History:	Thuy Bui					06/13/2005	6.6
Notes:		
Sample:
exec 	sp_get_BAFF_CampusConfigTables_66	54, 211, '', x
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
--Get the Required Tables for a BAFF PULL
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate_66 	@intEmployersID, 
																@intJobsID,
																@varLSPrefix,
																@intEmployers 					= 1,
																@intEmployersLocation			= 1,
																@intProducts					= 1,
																@intOptions						= 1,
																@intOrgFieldsValues				= 1,
																@intPayCycleAndCalendar			= 1,
																@intClassesOptions 				= 1,
																@intClasses 					= 1,
																@inteePersonStatus 				= 1,
																@intNegativesOptions 			= 1,
																@inteeCoverageLevels 			= 1,
																@intOptionsCoverageLevels 		= 1,
																@inteeEvents 					= 1,
																@inteeElectionType 				= 1,
																@inteeDependentRelation 		= 1,
																@inteeGender					= 1,
																@inteeMaritalStatus				= 1,
																@inteeSalutation				= 1,
																@inteeDependentStatus			= 1,
																@intEmployerPersonStatus		= 1,
																@intEmployersLocationOption		= 1,
																@intEmployerDependentRelation 	= 1,
																@intOptionsLevels				= 1,
																@intNextYearPayCycleAndCalendar	= 1,
																@inteeIRSEvent					= 1
															
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
-- Get the Real Campus EmployersID From the Employers Table
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = CAST(@intEmployersID as varchar)
IF @@ERROR != 0 OR @@ROWCOUNT = 0 
	BEGIN
		IF	@@ROWCOUNT = 0
			SET	@intError = 4
		ELSE
			SET @intError = 3
		GOTO ERRORHANDLER
	END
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
			WHEN 1 THEN 'Error There was a Problem getting the BAFF Campus Config Tables'
			WHEN 2 THEN 'Error There was a Problem calling the sp to get the Config Tables'
			WHEN 3 THEN 'Error There was a Problem Getting the CampusID'
			WHEN 4 THEN 'Error Employer Requested was not Extracted From Campus - No Employer in Employers Table'
			END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
