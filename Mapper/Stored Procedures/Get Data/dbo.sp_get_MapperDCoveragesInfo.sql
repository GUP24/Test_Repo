/****** Object:  Stored Procedure dbo.sp_get_MapperDCoveragesInfo    Script Date: 2002-05-09 2:14:29 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperDCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperDCoveragesInfo]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperDCoveragesInfo    Script Date: 2002-05-09 2:14:29 PM ******/
CREATE PROCEDURE [dbo].[sp_get_MapperDCoveragesInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper DependentCoverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
			Hung Bui	Modified	05/09/2002	Added code for 4.0
			Hung Bui	Modified	07/25/2002	Clean up for 4.5 Release
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	dc.*
FROM	Dependents50 AS d 
		INNER JOIN AppDependentCoverage50 AS dc 
			ON 	dc.[mapJobsID] 		= 	d.[mapJobsID]
			AND	dc.[DependentsID]	= 	d.[DependentsID]
			-- AND		((dc.ChangeFlag IS NULL) OR (dc.ChangeFlag NOT IN ('I', 'U')))
			AND		(
						dc.[ChangeFlag] IS NULL OR 
						dc.[ChangeFlag] = 'S'
					)
			--		CampusDependentsID will be updated when Dependent record inserted onto Campus DB
			--		We should not have any record that CampusDependentsID is NULL
			AND		dc.[CampusDependentsID] IS NOT NULL
WHERE	d.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(d.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		dc.[DependentCoveragesID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

