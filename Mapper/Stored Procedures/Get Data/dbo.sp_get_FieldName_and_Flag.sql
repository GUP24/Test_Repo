SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_FieldName_and_Flag    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_FieldName_and_Flag]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_FieldName_and_Flag]
GO

CREATE PROCEDURE [dbo].[sp_get_FieldName_and_Flag]
	@intMapJobId		int,
	@vcTableName		varchar(30)

/******************************************************************
Purpose :   This stored procedure will retrieve FieldName and UpdateFlag for a source table

Inputs  :		@intMapJobId	Job ID   

Returns :   	a recordset of data

Authors :	Hung Bui		Created		07/27/2001
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	*
FROM 		dbo.mapFieldRelations 
WHERE 	mapJobsID = -1
AND		SourceTableName = UPPER(LTRIM(RTRIM(@vcTableName)))
AND 		UpdateFlag = 1
AND		FieldName NOT IN
(
SELECT	FieldName
FROM 		dbo.mapFieldRelations 
WHERE 	mapJobsID = @intMapJobId
AND		SourceTableName = UPPER(LTRIM(RTRIM(@vcTableName)))
)

UNION

SELECT 	*
FROM 		dbo.mapFieldRelations 
WHERE 	mapJobsID = @intMapJobId
AND		SourceTableName = UPPER(LTRIM(RTRIM(@vcTableName)))
AND 		UpdateFlag = 1

ORDER BY
		FieldName

RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

