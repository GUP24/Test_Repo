SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_All_mapFieldRelation_For_Job    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_All_mapFieldRelation_For_Job]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_All_mapFieldRelation_For_Job]
GO

CREATE PROCEDURE [dbo].[sp_get_All_mapFieldRelation_For_Job]
	@imapJobID	int,
	@iConfigID	int

/******************************************************************
Purpose :   This stored procedure will retrieve all data from mapFieldRelations table for a job.
			It will return all fields that are own by Campus. Therefore, the interface will not
			update data in Campus w/ value from the input file.

Inputs  :	@intMapJobId	Job ID   

Returns :   a recordset of data

Authors :	Thuy Bui		Created		09/14/2005
			Thuy Bui		01/17/2006	Get data for this job only
*******************************************************************/

AS

SET NOCOUNT ON

/*
DECLARE	@imapJobID	int,
		@iConfigID	int

SELECT	@imapJobID	= xxx,
		@iConfigID	= 5
*/

SELECT 	FR.*
FROM 	dbo.mapFieldRelations AS FR
		INNER JOIN mapDataSync AS DS	ON	DS.[ConfigID]		=	@iConfigID
										AND	DS.[MapperTable] 	= 	FR.[SourceTableName]
WHERE 	FR.[mapJobsID] 	=  	-1
AND 	FR.[UpdateFlag] = 	0

UNION

SELECT 	FR.*
FROM 	dbo.mapFieldRelations AS FR
		INNER JOIN mapDataSync AS DS	ON	DS.[ConfigID]		=	@iConfigID
										AND	DS.[MapperTable] 	= 	FR.[SourceTableName]
WHERE 	FR.[mapJobsID] 	=  	@imapJobID
AND 	FR.[UpdateFlag] = 	0

ORDER BY
		FR.[SourceTableName],
		FR.[FieldName]

		
RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

