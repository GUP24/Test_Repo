CREATE PROCEDURE [stage].[sp_get_New_Employer_For_Business_Area]
(
	@intBusinessAreaID int,
	@varEmployerName varchar(50),
	@intSourceExternalID int,
	@varExcludeEmpList varchar(255) = NULL,
	@intNewEmployerID int = NULL output
)

AS

/*************************************************************************
Purpose :	Returns employers for a given business area
Inputs	:	
Returns	:	
Created	:	04/29/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT @intNewEmployerID = MAX(me.mapEmployersID) + 1
FROM mapEmployers me
	INNER JOIN mapJobs mj
		ON me.mapEmployersID = mj.mapEmployersID
	INNER JOIN mapInterfaceTypes i
		ON mj.mapInterfaceTypeID = i.mapInterfaceTypeID
WHERE i.mapBusinessAreaID = @intBusinessAreaID
	AND me.mapEmployersID NOT IN (SELECT * FROM Split(@varExcludeEmpList,','))

WHILE EXISTS (SELECT 1 FROM mapEmployers WHERE mapEmployersID = @intNewEmployerID)
BEGIN
	SET @intNewEmployerID = @intNewEmployerID + 1
END

INSERT INTO mapEmployers (mapEmployersID, EmployerName, SourceExternalID)
SELECT @intNewEmployerID, @varEmployerName, @intSourceExternalID

END TRY
BEGIN CATCH
	--Get the SP Name from the SysObjects Table
	SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)
END CATCH

GO

EXEC DBA.StageToDBO

GO
