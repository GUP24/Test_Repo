/****** Object:  Stored Procedure dbo.sp_get_MapperBenPctInfo    Script Date: 2002-05-09 2:09:09 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperBenPctInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperBenPctInfo]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperBenPctInfo    Script Date: 2002-05-09 2:09:09 PM ******/
CREATE PROCEDURE [dbo].[sp_get_MapperBenPctInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper BeneficiaryPercentage table
			This only use during Census Load

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
			Hung Bui	Modified	05/09/2002	Added code for 4.0
			Hung Bui	Modified	07/25/2002	Clean up for 4.5 Release
			Thuy Bui	Modified	07/15/2004	Pull data with change flag Null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	bp.*
FROM	Dependents50 AS d 
		INNER JOIN BeneficiaryCoveragePercents50 AS bp 
			ON 	bp.[mapJobsID] 		= 	d.[mapJobsID]
			AND	bp.[DependentsID]	= 	d.[DependentsID]
			-- AND		((bp.ChangeFlag IS NULL) OR (bp.ChangeFlag NOT IN ('I', 'U')))
			AND		(
						bp.[ChangeFlag] IS NULL OR 
						bp.[ChangeFlag] = 'S'
					)
			--		CampusDependentsID will be updated when Dependent record inserted onto Campus DB
			--		We should not have any record that CampusDependentsID is NULL
			AND		bp.[CampusDependentsID] IS NOT NULL
WHERE	d.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(d.[ChangeFlag], ''))	!= 	'E'
ORDER BY	
		bp.[DependentsID]

RETURN













GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

