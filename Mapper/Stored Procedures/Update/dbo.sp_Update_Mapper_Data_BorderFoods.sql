CREATE PROCEDURE stage.sp_Update_Mapper_Data_BorderFoods
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		Created		01/28/2003
			Hung Bui		Modified	04/25/2003
										5.0

History:	

Notes:		

		6.6	Salary Processing for Terminated Employees
			o  When an employee is passed with a terminated status, 
				CY Salary1, CY Salary2 and CY Salary3 will be frozen.

			o A re-hire should be treated like a new hire with no frozen salary fields.

Sample:

exec 	sp_Update_Mapper_Data_Belcan 26, 268
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 268
*/

UPDATE	Sal
SET		[Salary1Value] = SALC.[Salary1Value],
		[Salary2Value] = SALC.[Salary2Value],
		[Salary3Value] = SALC.[Salary3Value]
FROM	PersonSalaryValue50 AS Sal
		INNER JOIN PersonSalaryValueCampus as SALC ON Sal.CampusPersonsID = SALC.PersonsID
		INNER JOIN Persons50 AS P ON P.[PersonsID] = Sal.[PersonsID]
WHERE	Sal.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL
AND		P.[eePersonStatusID] = 1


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
			WHEN 1 THEN 'Error There was a Problem Updating Class Date for New Hires'
			WHEN 2 THEN 'Error There was a Problem Updating Class Date for Rehires'
			WHEN 3 THEN 'Error There was a Problem Deleting Class_Change_But_Class_Date_Is_Null records'
			WHEN 4 THEN 'Error There was a Problem Updating Class Date'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
