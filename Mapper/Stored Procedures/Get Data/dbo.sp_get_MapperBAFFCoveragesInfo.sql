SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonCoveragesInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperBAFFCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperBAFFCoveragesInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperBAFFCoveragesInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper BAFF Coverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Chris Richards	Created		06/25/2001
*******************************************************************/

AS

SET NOCOUNT ON

SELECT  ec.*

FROM	BAFFInEmployeeCoverage ec

WHERE	ec.mapJobsID = @intMapJobID
AND		ec.ErrorFlag IS NULL
AND		ec.ActionFlag IS NULL

ORDER BY	
		ec.SSN, EC.ProductsID


RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

