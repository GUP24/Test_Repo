CREATE PROCEDURE stage.sp_Update_Mapper_Data_Bombardier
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

Authors	:	Hung Bui		02/05/2003

History:	Hung Bui		02/05/2003		Created
			Hung Bui		Modified		04/25/2003
											5.0
			Hung Bui		Modified		06/03/2003
											Version 1.5

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Bombardier 28, 324
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 28
	SET @intJobsID 				= 324
*/


/******************************************************************
	Default value for this field is LocationChangeDate
	If OrgField6ID changes, use FileDate/Date of change
*******************************************************************/
UPDATE	OD
SET		[OrgDate1] = GETDATE()
FROM	PersonOrgValue50 AS OV
		INNER JOIN PersonOrgValueCampus AS OVC
			ON OVC.[PersonsID] = OV.[CampusPersonsID]
		INNER JOIN PersonOrgDateValue50 AS OD
			ON OD.[PersonsID] = OV.[PersonsID]
WHERE	OV.mapEmployersID = @intEmployersID
AND		OV.mapJobsID = @intJobsID
AND		ISNULL(OV.[OrgField6ID ], '') != ISNULL(OVC.[OrgField6ID ], '')


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
	For New Hires, use HireDate
*******************************************************************/
UPDATE	OD
SET		[OrgDate1] = P.[HireDate]
FROM	Persons50 AS P
		INNER JOIN PersonOrgDateValue50 AS OD
			ON OD.[PersonsID] = P.[PersonsID]
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS Null				-- New Hires


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
	ClassDate, AddressChangeDate, LocationChangeDate
	For New Hires, use HireDate
*******************************************************************/
UPDATE	P
SET		[ClassDate] = [HireDate],
		[AddressChangeDate] = [HireDate],
		[LocationChangeDate] = [HireDate]
FROM	Persons50 AS P
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS Null				-- New Hires


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Update OrgDate1 with file date.'
			WHEN 2 THEN 'Error There was a Problem Update OrgDate1 with HireDate.'
			WHEN 3 THEN 'Error There was a Problem Update ClassDate, AddressChangeDate, and LocationChangeDate with HireDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
