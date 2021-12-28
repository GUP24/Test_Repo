CREATE procedure stage.sp_br_GetEmployerOverrideID (
					@intEmployersID 			int, 
					@intJobsID 					int,
					@intEmployersOverrideID int OUTPUT)
						
/******************************************************************
Purpose :   This program will output the EmployersOverride value 
			(from mapJobsRegistry)

Inputs  :   intEmployersID
			intJobsID
				
Returns :   intEmployersOverrideID

Authors	:	Gopala						02/02/2009

History:	Thuy Bui					02/02/2009	Created

*******************************************************************/

AS

SET NOCOUNT ON


DECLARE	@intError				int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


/**********************************************************
	Query mapJobsRegistry to check for 'EmployerOverride'.
	If Exists, use this value instead of mapEmployersID
***********************************************************/
SET @intEmployersOverrideID = ISNULL((SELECT Value FROM mapJobsRegistry WHERE mapJobsID = @intJobsID AND KeyValue = 'EmployerOverride'),@intEmployersID)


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
			WHEN 1 THEN 'Error in getting EmployerOverrideValue'
			
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
