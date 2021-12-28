SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_copy_BAFFIn_Tables    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_copy_BAFFIn_Tables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_copy_BAFFIn_Tables]
GO

CREATE PROCEDURE [dbo].[sp_copy_BAFFIn_Tables]
	@iEmpID	int,
	@iJobID	int

AS

SET NOCOUNT ON

-- Delete data from tables
DELETE
FROM		BAFFInEmpError
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

DELETE
FROM		BAFFInEmpCovgError
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

DELETE
FROM		BAFFInPendEmpCovgError
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

-- Don't delete dependents info for PNM
-- We need the original DependentsID
IF @iEmpID != 51
	BEGIN
		DELETE
		FROM		BAFFInDepError
		WHERE	mapEmployersID = @iEmpID
		AND		mapJobsID = @iJobID
	END

DELETE
FROM		BAFFInDepCovgError
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

DELETE
FROM		BAFFInBenPctError
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

-- Copy data into tables
INSERT INTO 	BAFFInEmpError
SELECT	*
FROM		BAFFInEmployees
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

INSERT INTO 	BAFFInEmpCovgError
SELECT	*
FROM		BAFFInEmployeeCoverage
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

INSERT INTO 	BAFFInPendEmpCovgError
SELECT	*
FROM		BAFFInPendingEmployeeCoverage
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

INSERT INTO	BAFFInDepError
SELECT	*
FROM		BAFFInDependents
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

INSERT INTO	BAFFInDepCovgError
SELECT	*
FROM		BAFFInDependentCoverage
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

INSERT INTO	BAFFInBenPctError
SELECT	*
FROM		BAFFInBeneficiaryPercentage
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

RETURN




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

