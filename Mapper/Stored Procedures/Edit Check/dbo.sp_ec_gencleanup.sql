SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_gencleanup    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_gencleanup]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_gencleanup]
GO


CREATE PROCEDURE [dbo].[sp_ec_gencleanup](	@intEmployersID as int,
					@intJobsID as int,
					@varTableName as VARCHAR(50))
AS
			      
DECLARE @varSelect as Varchar(1000)
SET NOCOUNT ON

--Delete Error rows from Campus clone tables

SELECT @varSelect = '	DELETE DependentCoverage
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND PersonsID IN (SELECT P.PersonsID FROM Persons P, ' + @varTableName + ' Data 
		  			  WHERE P.SSN = DATA.emp_ssn
		  			  AND Data.ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)


SELECT @varSelect = '	DELETE Dependents
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND PersonsID IN (SELECT P.PersonsID FROM Persons P, ' + @varTableName + ' Data 
		  			  WHERE P.SSN = DATA.emp_ssn
		  			  AND Data.ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)


SELECT @varSelect = '	DELETE PersonCoverage
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND PersonsID IN (SELECT P.PersonsID FROM Persons P, ' + @varTableName + ' Data 
		  			  WHERE P.SSN = DATA.emp_ssn
		  			  AND Data.ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)


SELECT @varSelect = '	DELETE Persons
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND SSN IN (SELECT emp_ssn FROM ' + @varTableName + 
		  		    ' WHERE ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)

--Delete Error rows from Campus imported tables

SELECT @varSelect = '	DELETE DependentCoverageCampus
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND PersonsID IN (SELECT P.PersonsID FROM PersonsCampus P, ' + @varTableName + ' Data 
		  			  WHERE P.SSN = DATA.emp_ssn
		  			  AND Data.ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)


SELECT @varSelect = '	DELETE DependentsCampus
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND PersonsID IN (SELECT P.PersonsID FROM PersonsCampus P, ' + @varTableName + ' Data 
		  			  WHERE P.SSN = DATA.emp_ssn
		  			  AND Data.ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)


SELECT @varSelect = '	DELETE PersonCoverageCampus
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND PersonsID IN (SELECT P.PersonsID FROM PersonsCampus P, ' + @varTableName + ' Data 
		  			  WHERE P.SSN = DATA.emp_ssn
		  			  AND Data.ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)


SELECT @varSelect = '	DELETE PersonsCampus
			WHERE eMapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) +
			' AND  eMapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
			' AND SSN IN (SELECT emp_ssn FROM ' + @varTableName + 
		  		    ' WHERE ErrorFlag = 1)'
		  			  
		  			  
--print (@varSelect)
exec (@varSelect)



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

