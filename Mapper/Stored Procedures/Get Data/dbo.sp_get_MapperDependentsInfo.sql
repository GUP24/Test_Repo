SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperDependentsInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperDependentsInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperDependentsInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperDependentsInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper Dependents table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
			Hung Bui	Modified	05/09/2002	Added code for 4.0
			Hung Bui	Modified	07/25/2002	Clean up for 4.5 Release
			Hung Bui	Modified	03/20/2003	Clean up for 5.0 Release
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	d.*
FROM	Persons50 AS p 
		INNER JOIN Dependents50 AS d 
			ON 	d.[mapJobsID]	= 	p.[mapJobsID]
			AND	d.[PersonsID] 	= 	p.[PersonsID]
			-- AND		((d.ChangeFlag IS NULL) OR (d.ChangeFlag NOT IN ('I', 'U')))
			AND		(
						d.[ChangeFlag] IS NULL OR 
						d.[ChangeFlag] = 'S'
					)
			--		CampusPersonsID will be updated when Person record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		d.[CampusPersonsID] IS NOT NULL
WHERE	p.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(p.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		d.[DependentsID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

