SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_gen    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_gen]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_gen]
GO




CREATE PROCEDURE [dbo].[sp_ec_gen] (		@intEmployersID int,
					@intJobsID  int,
					@varTableName  VARCHAR(50),
					@varArchTableName  VARCHAR(50),
			        	@varColName  VARCHAR(50))
AS

DECLARE @varSelect  Varchar(2000)
DECLARE @intmapErrorCodesID 	 int
DECLARE @intLastLoad  int
DECLARE @varErrorWhere  Varchar(1600)
DECLARE @VarErrName  Varchar(30)
DECLARE @intLoadLogId  int

SET NOCOUNT ON


SELECT @intLastLoad = MAX(mapFileLoadLogID) 
FROM mapFileLoadLog
WHERE mapJobsID = @intJobsID
AND LoadSuccess = 1 

SELECT @intLoadLogId =  MAX(mapFileLoadLogID) 
FROM mapFileLoadLog
WHERE mapJobsID = @intJobsID

--1 Edit check for Termination on Death (TD)

SELECT 	@VarErrName = 'status_chg1'

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P, ' + @varArchTableName + ' PA 
			  Where	PA.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
 		    	' AND   PA.eePersonStatusID = 2
 		    	  AND 	PA.eMapJobsID = P.eMapJobsID
 		    	  AND   PA.SSN = P.SSN 
 		    	  AND 	P.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND	P.eePersonStatusID <> 2 '
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)
	
--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere


--2 Edit check for Termination (TE,TM)

SELECT 	@VarErrName = 'status_chg2', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P, ' + @varArchTableName + ' PA  
			  Where	PA.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
 		    	' AND   PA.eePersonStatusID IN (1, -1)
 		    	  AND 	PA.eMapJobsID = P.eMapJobsID
 		    	  AND   PA.SSN = P.SSN 
 		    	  AND 	P.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND	P.eePersonStatusID = 5 '
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)
	
--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere


--3 Edit check for Termination(TE,TM) and Rehire(AC)  

SELECT 	@VarErrName = 'status_chg3', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P, ' + @varArchTableName + ' PA 
			  Where	PA.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
 		    	' AND   PA.eePersonStatusID IN (1, -1)
 		    	  AND 	PA.eMapJobsID = P.eMapJobsID
 		    	  AND   PA.SSN = P.SSN 
 		    	  AND 	P.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND	P.eePersonStatusID = 14
 		    	   AND 	P.TerminationDate IS NOT NULL'
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)
	
--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere


--4 Edit check for same DateOfBirth  

SELECT 	@VarErrName = 'dob_chg1', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P, ' + @varArchTableName + ' PA 
			  Where	PA.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
 		    	' AND 	PA.eMapJobsID = P.eMapJobsID
 		    	  AND   PA.SSN = P.SSN 
 		    	  AND 	P.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND	P.DateOfBirth <> PA.DateOfBirth'
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)

--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere


--5 Edit check for same Gender  

SELECT 	@VarErrName = 'gender_chg1', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P, ' + @varArchTableName + ' PA 
			  Where	PA.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
 		    	' AND 	PA.eMapJobsID = P.eMapJobsID
 		    	  AND   PA.SSN = P.SSN 
 		    	  AND 	P.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND	P.eeGenderID <> PA.eeGenderID'
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)

--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere


--6 Edit check for same TerminationDate  

SELECT 	@VarErrName = 'dot_chg1', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P, ' + @varArchTableName + ' PA 
			  Where	PA.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
 		    	' AND 	PA.eMapJobsID = P.eMapJobsID
			  AND 	PA.TerminationDate IS NOT NULL
 		    	  AND   PA.SSN = P.SSN 
 		    	  AND 	P.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND	P.TerminationDate <> PA.TerminationDate
			  AND   P.TerminationDate IS NOT NULL'
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)

--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere

--7 Edit check for New SSN  

SELECT 	@VarErrName = 'ssn_new1', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P
			  Where	P.eMapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND   P.ssn NOT IN (SELECT PC.ssn FROM personsCampus PC
					      WHERE P.ssn = PC.ssn)
			  AND (P.eePersonStatusID IN (5,2,1,-1) 
				OR P.TerminationDate IS NOT NULL)'
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)

--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere


--8 Edit check for same Classcode change

SELECT 	@VarErrName = 'classcode_doh_chg1', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P,  ' + @varArchTableName + ' PA1
			  Where	P.MapFileLoadLogID ' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND   P.ssn NOT IN (SELECT Distinct PA.ssn FROM ' + @varArchTableName + ' PA 
					      WHERE PA.SSN = P.SSN
					      AND PA.MapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
					      ' AND (ISNULL(PA.eeClassID,0) = ISNULL(P.eeClassID,0)
					      	AND ISNULL(PA.ClassDate,getdate()) = ISNULL(P.ClassDate,getdate()))
						OR (ISNULL(PA.eeClassID,0) <> ISNULL(P.eeClassID,0)
					      	AND ISNULL(PA.ClassDate,getdate()) <> ISNULL(P.ClassDate,getdate())))
 		    	 AND PA1.MapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) + '
			 AND P.MapJobsID = PA1.MapJobsID
			 AND P.SSN = PA1.SSN
			 AND P.ClassDate <= PA1.ClassDate
			 AND P.ClassDate IS NOT NULL
			 AND PA1.ClassDate IS NOT NULL'
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)

--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere


--9 Edit check for Status change

SELECT 	@VarErrName = 'status_doh_chg1', @varSelect =  '',  @varErrorWhere = ''

SELECT @varSelect = 	'UPDATE '+ @varTableName + 
 		    	' SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND PersonsID IN 	(SELECT Distinct P.PersonsId ' 

SELECT @varErrorWhere = ' FROM Persons P, ' + @varArchTableName + ' PA 
			  Where	PA.MapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLastLoad) +
 		    	' AND 	PA.MapJobsID = P.MapJobsID
 		    	  AND   PA.SSN = P.SSN 
 		    	  AND 	P.MapFileLoadLogID' + ' = ' + CONVERT(VARCHAR(20),@intLoadLogId) +
 		    	' AND	ISNULL(P.HireDate,getdate()) <> ISNULL(PA.HireDate,getdate())
			  AND   PA.eePersonStatusID NOT IN (1,-1)
			  AND 	P.eePersonStatusID <> 14'
 		    	  
SELECT  @varSelect = @varSelect + @varErrorWhere + ')'

--print (@varSelect)
exec (@varSelect)

--Error Logging 
exec sp_ec_genErr	@intJobsID ,
			@varColName ,
			@VarErrName ,
			@varErrorWhere

--Deletion of error records from campus tables
exec sp_ec_gencleanup	@intEmployersID ,
			@intJobsID,
			@varTableName 


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

