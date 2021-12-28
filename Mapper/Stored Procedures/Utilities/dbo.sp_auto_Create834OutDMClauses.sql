create procedure stage.sp_auto_Create834OutDMClauses
								(
								@intEmployersID	int, 
								@intJobsID		int,
								@intEmpFrom		int,
								@intEmpWhere	int,
								@intDepFrom		int,
								@intDepWhere	int
								)


AS


/******************************************************************
Purpose :	This Proc will associate the Clause to the Table for the specified job
				If the Table has [Emp] in the name it will assign the Employee clause
				If the Table has [Dep] in the name it will assign the Dependent Clause
				If it does not have either it will assign the Employee Clause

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

DECLARE	@intDMTableID	int
DECLARE	@varDMTableName	varchar(255)

SET	NOCOUNT ON

/****
Purge existing records
****/
DELETE
FROM	mapDMTableClause
WHERE	mapJobsID = @intJobsID

DECLARE Csr CURSOR FOR
SELECT 	G.mapDMTableID, T.DMTableName
FROM	mapDMGroupTable G
		INNER JOIN mapDMTable T
			ON G.mapDMTableID = T.mapDMTableID
WHERE	G.mapDMGroupID = 1


SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @intDMTableID, @varDMTableName
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
		
		IF CHARINDEX('[Emp]',@varDMTableName) > 0
			INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,@intDMTableID, @intEmpFrom, @intEmpWhere)
		ELSE
			BEGIN
				IF CHARINDEX('[Dep]',@varDMTableName) > 0
					INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,@intDMTableID, @intDepFrom, @intDepWhere)
				ELSE
					INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,@intDMTableID, @intEmpFrom, @intEmpWhere)
			END
    END
    FETCH NEXT FROM Csr INTO @intDMTableID, @varDMTableName
    
END
CLOSE Csr
DEALLOCATE Csr

/*
--Employee
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,1  ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,3  ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,5  ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,7  ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,9  ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,11 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,13 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,15 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,17 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,19 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,21 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,23 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,25 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,27 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,29 ,@intEmpFrom,@intEmpWhere)

--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,35 ,@intEmpFrom,@intEmpWhere)
--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,37 ,@intEmpFrom,@intEmpWhere)
--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,39 ,@intEmpFrom,@intEmpWhere)

INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,41 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,43 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,45 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,47 ,@intEmpFrom,@intEmpWhere)

--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,61 ,@intEmpFrom,@intEmpWhere)
--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,63 ,@intEmpFrom,@intEmpWhere)
--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,65 ,@intEmpFrom,@intEmpWhere)
--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,67 ,@intEmpFrom,@intEmpWhere)

INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,69 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,71 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,73 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,75 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,77 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,79 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,81 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,83 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,85 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,87 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,89 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,91 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,93 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,95 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,97 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,99 ,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,105,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,107,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,109,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,111,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,113,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,115,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,117,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,119,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,120,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,121,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,122,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,123,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,124,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,125,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,126,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,127,@intEmpFrom,@intEmpWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,128,@intEmpFrom,@intEmpWhere)

--Dependents
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,2  ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,4  ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,6  ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,8  ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,10 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,12 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,14 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,16 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,18 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,20 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,22 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,24 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,26 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,28 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,30 ,@intDepFrom,@intDepWhere)

--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,36 ,@intDepFrom,@intDepWhere)
--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,38 ,@intDepFrom,@intDepWhere)
--INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,40 ,@intDepFrom,@intDepWhere)

INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,42 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,44 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,46 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,48 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,50 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,52 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,54 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,56 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,57 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,58 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,59 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,60 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,62 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,64 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,66 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,68 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,70 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,72 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,74 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,76 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,78 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,80 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,82 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,84 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,86 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,88 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,90 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,92 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,94 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,96 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,98 ,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,100,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,110,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,112,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,114,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,116,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,118,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,129,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,130,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,131,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,132,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,133,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,134,@intDepFrom,@intDepWhere)
INSERT INTO mapDMTableClause (mapJobsID,mapDMTableID,mapDMFromClauseID,mapDMWhereClauseID) VALUES (@intJobsID,135,@intDepFrom,@intDepWhere)
*/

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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
