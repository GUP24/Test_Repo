   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_Standard_CodeCheck]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_Standard_CodeCheck]
GO



CREATE PROCEDURE dbo.sp_ec_Standard_CodeCheck
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)

WITH ENCRYPTION

AS


/******************************************************************
Purpose :	This Proc will do all the standard code check

Inputs  :   intEmployersID
			intJobsID
		
Returns :   None

Authors	:	Hung Bui	06/10/2002

History:	Hung Bui	06/10/2002		CREATED

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID			int

SET	@intEmployersID = 56
SET	@intJobsID = 217

EXEC 	sp_ec_Standard_CodeCheck 	@intEmployersID, @intJobsID

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcTableName	varchar(50)


/******************************************************************
	BAFFInEmployees
*******************************************************************/
SET @vcTableName = 'BAFFInEmployees'

-- LocationName (EmployersLocation)
EXEC sp_ec_codecheck_employerslocationname1		@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'

-- SalutationID (eeSalutation)

-- Gender (eeGender)

-- MaritalStatusID (eeMaritalStatus)

-- ClassID (eeClasses)

-- PersonStatusID (eePersonStatus)

-- PayCycleID (PayCycle)



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage, '')
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

