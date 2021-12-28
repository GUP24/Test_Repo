SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_Mapper_EOI_Info    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_Mapper_EOI_Info]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_Mapper_EOI_Info]
GO

CREATE PROCEDURE [dbo].[sp_get_Mapper_EOI_Info]
		@intMapEmpID	int,
		@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper CampusEOIImport66 table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Thuy Bui	Created		07/27/2005
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	pp.*
FROM	CampusEOIImport66 AS pp
WHERE	pp.[mapJobsID] 	= 	@intMapJobID
AND		(
			pp.[ChangeFlag] IS NULL OR 
			pp.[ChangeFlag] = 'S'
		)
ORDER BY	
		pp.[TaxPayerID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

