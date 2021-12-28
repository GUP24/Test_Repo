SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[Stp_GetCurrentYearPersonBenefit_NYSave]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[Stp_GetCurrentYearPersonBenefit_NYSave]
GO

CREATE PROCEDURE [dbo].[Stp_GetCurrentYearPersonBenefit_NYSave]
(
	@intPersonsID 	INT,
	@intProductsID 	INT,
	@intEmployersID INT,
	@datEffDate 	SMALLDATETIME,
	@csrResults	CURSOR VARYING OUTPUT
)
/******************************************************************************************
PROCEDURE NAME:	Stp_GetCurrentYearPersonBenefit_NYSave
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/16/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
WITH ENCRYPTION
AS
SET NOCOUNT ON

DECLARE @intRowCount 	INT,
	@intOptID	INT

SELECT @intRowCount  = (SELECT COUNT(*) FROM	AppPersonCoverage 
			WHERE PersonsID = @intPersonsID 
			AND ProductsID = @intProductsID 
			AND EmployersID = @intEmployersID 
			AND eeApprovalFlagID = 1 
			AND DATEDIFF(DAY, CoverageChangeDate, @datEffDate) >= 0 
			AND (CoverageEndDate IS NULL
				OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0))
IF @intRowCount > 0 
BEGIN
	SET @csrResults = CURSOR
	FORWARD_ONLY STATIC FOR
	SELECT 	AppPersonRecordID,
    		PersonsCoverageID 
	FROM	AppPersonCoverage 
	WHERE PersonsID = @intPersonsID 
	AND ProductsID = @intProductsID 
	AND EmployersID = @intEmployersID 
	AND eeApprovalFlagID = 1
	AND DATEDIFF(DAY, CoverageChangeDate, @datEffDate) >= 0 
	AND (CoverageEndDate IS NULL
		OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0)
	OPEN @csrResults	
END
ELSE
BEGIN
	SET @csrResults = CURSOR
	FORWARD_ONLY STATIC FOR
	SELECT	-1,
    		PersonsCoverageID
	FROM PersonCoverage 
	WHERE PersonsID = @intPersonsID 
	AND ProductsID = @intProductsID 
	AND EmployersID = @intEmployersID 	
	AND (CoverageEndDate IS NULL
	OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0)
	OPEN @csrResults	
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_GetCurrentYearPersonBenefit_NYSave]  TO [eeCampus]
GO