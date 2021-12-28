CREATE PROCEDURE stage.sp_get_Mapper45_Tables
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper45	@intEmployersID,
										@intJobsID,
										@intPersons 						= 1,
										@intPersonCoverage 					= 1,
										@intDependents 						= 1,
										@intDependentCoverage 				= 1,
										@intBeneficiaryCoveragePercents 	= 1,
										@intPendingPersonCoverage 			= 1,
										@intPersonDependentCobraCoverage	= 1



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
			WHEN 1 THEN 'Error There was a Problem moving the data from the Campus Tables to the ...45 Tables.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
