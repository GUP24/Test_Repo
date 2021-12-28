CREATE PROCEDURE stage.sp_MCC_GetJobDMTable
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Bobby Viall					10/25/2010
				Added -2 to WHERE clause to include BATL defaults

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SET NOCOUNT ON

--Create the Table
CREATE TABLE #tmpDM
	(
		mapJobsID				int,
		mapDMTableID			int,
		ProcessOrder			int,
		ProcessGroupID			int,
		DMTableName				varchar(100),
		RecordType				varchar(10),
		TableName				varchar(100),
		mapDMFromClauseID		int,
		mapDMWhereClauseID		int,
		[FromClauseName]		varchar(50),
		[WhereClauseName]		varchar(50),	
		[DEFmapDMFromClauseID]	int,
		[DEFmapDMWhereClauseID]	int,
		[DEFFromClauseName]		varchar(50),
		[DEFWhereClauseName]	varchar(50),	
		[ActiveDM]				int
	)


INSERT INTO #tmpDM
SELECT	@intJobsID,
		b.mapDMTableID,
		z.ProcessOrder,
		z.ProcessGroupID,
		b.DMTableName,
		d.RecordType,
		c.TableName,
		NULL				as mapDMFromClauseID,
		NULL				as mapDMWhereClauseID,
		NULL				as [FromClauseName],
		NULL				as [WhereClauseName],	
		NULL				as [DEFmapDMFromClauseID],
		NULL				as [DEFmapDMWhereClauseID],
		NULL				as [DEFFromClauseName],
		NULL				as [DEFWhereClauseName],	
		0					as [ActiveDM]
FROM	mapDMTable b
		INNER JOIN mapDMGroupTable Z
				ON b.mapDMTableID = Z.mapDMTableID
		INNER JOIN mapTables c
				ON  b.mapTablesID = c.mapTablesID
		INNER JOIN mapRecordTypes d
				ON  c.mapRecordTypesID = d.mapRecordTypesID
WHERE	Z.mapDMGroupID = 1

/*** Get DM Tables only for the Job ***/
INSERT INTO #tmpDM
SELECT	JDT.mapJobsID,
		JDT.mapDMTableID,
		JDT.ProcessOrder,
		JDT.ProcessGroupID,
		b.DMTableName,
		d.RecordType,
		c.TableName,
		NULL				as mapDMFromClauseID,
		NULL				as mapDMWhereClauseID,
		NULL				as [FromClauseName],
		NULL				as [WhereClauseName],	
		NULL				as [DEFmapDMFromClauseID],
		NULL				as [DEFmapDMWhereClauseID],
		NULL				as [DEFFromClauseName],
		NULL				as [DEFWhereClauseName],	
		0					as [ActiveDM]
FROM	mapDMTable b
		INNER JOIN mapJobsDMTable JDT
				ON b.mapDMTableID = JDT.mapDMTableID
		INNER JOIN mapTables c
				ON  b.mapTablesID = c.mapTablesID
		INNER JOIN mapRecordTypes d
				ON  c.mapRecordTypesID = d.mapRecordTypesID
		LEFT JOIN #tmpDM T
				ON JDT.mapJobsID = T.mapJobsID
				AND	JDT.mapDMTableID = T.mapDMTableID
WHERE	JDT.mapJobsID = @intJobsID
AND		T.mapJobsID IS NULL

/************
	Update the Default Clauses
************/
UPDATE	T
SET		[DEFmapDMFromClauseID] 	= CF.mapDMClauseID,
		[DEFmapDMWhereClauseID]	= CW.mapDMClauseID,
		[DEFFromClauseName]		= CF.ClauseName,
		[DEFWhereClauseName]	= CW.ClauseName	
FROM	#tmpDM T
--		INNER JOIN mapDMGroupTable GT
--			ON T.mapDMTableID = GT.mapDMTableID
		INNER JOIN mapDMTableClause TC
			ON T.mapDMTableID = TC.mapDMTableID
		INNER JOIN mapDMClause CF
			ON TC.mapDMFromClauseID = CF.mapDMClauseID
		INNER JOIN mapDMClause CW
			ON TC.mapDMWhereClauseID = CW.mapDMClauseID
WHERE	TC.mapJobsID IN (-1,-2)
--AND		GT.mapDMGroupID = 1
	

UPDATE	T
SET		mapJobsID 		= JT.mapJobsID,
		ProcessOrder 	= JT.ProcessOrder,
		ProcessGroupID 	= JT.ProcessGroupID,
		ActiveDM 		= 1
FROM	#tmpDM T
		INNER JOIN mapJobsDMTable JT
			ON JT.mapJobsID = T.mapJobsID
			AND	JT.mapDMTableID = T.mapDMTableID
WHERE	JT.mapJobsID = @intJobsID


UPDATE	T
SET		mapDMFromClauseID 	= CF.mapDMClauseID,
		mapDMWhereClauseID	= CW.mapDMClauseID,
		FromClauseName 		= CF.ClauseName,
		WhereClauseName 	= CW.ClauseName
FROM	#tmpDM T
		INNER JOIN mapDMTableClause TC
			ON T.mapJobsID = TC.mapJobsID
			AND T.mapDMTableID = TC.mapDMTableID
		INNER JOIN mapDMClause CF
			ON TC.mapDMFromClauseID = CF.mapDMClauseID
		INNER JOIN mapDMClause CW
			ON TC.mapDMWhereClauseID = CW.mapDMClauseID
WHERE	TC.mapJobsID = @intJobsID


SET NOCOUNT OFF

SELECT	*
FROM	#tmpDM
ORDER BY 
		ProcessGroupID,
		ProcessOrder
		

DROP TABLE #tmpDM		

/*
SELECT	a.mapJobsID,
		a.mapDMTableID,
		a.ProcessOrder,
		a.ProcessGroupID,
		b.DMTableName,
		d.RecordType,
		c.TableName,
		e.mapDMFromClauseID,
		e.mapDMWhereClauseID,
		f.ClauseName		as [FromClauseName],
		f.FromWhereClause	as [FromClause],
		g.ClauseName		as [WhereClauseName],	
		g.FromWhereClause	as [WhereClause],
		0					as [ActiveDM]
FROM	mapJobsDMTable a
	INNER JOIN mapDMTable b
			ON  a.mapDMTableID = b.mapDMTableID
	INNER JOIN mapTables c
			ON  b.mapTablesID = c.mapTablesID
	INNER JOIN mapRecordTypes d
			ON  c.mapRecordTypesID = d.mapRecordTypesID
	LEFT JOIN 
		(mapDMTableClause e
			INNER JOIN mapDMClause f
					ON  e.mapDMFromClauseID = f.mapDMClauseID
			INNER JOIN mapDMClause g
					ON  e.mapDMWhereClauseID = g.mapDMClauseID
		)
		ON  a.mapJobsID = e.mapJobsID
		AND a.mapDMTableID = e.mapDMTableID
WHERE	a.mapJobsID = @intJobsID
ORDER BY 
		a.ProcessGroupID,
		a.ProcessOrder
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
