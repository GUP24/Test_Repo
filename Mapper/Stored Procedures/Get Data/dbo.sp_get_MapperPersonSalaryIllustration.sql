SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonSalaryIllustration    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonSalaryIllustration]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonSalaryIllustration]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonSalaryIllustration]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper Persons table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/19/2002
			Hung Bui	Mofified	03/20/2003
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			R. Collins	Modified	06/26/2006	
			Corrected join using SI.[CampusPersonsID] = P.[CampusPersonsID] instead of SI.[PersonsID] = P.[PersonsID]
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	Distinct SI.*
FROM	Persons50 AS P
		INNER JOIN PersonSalaryIllustration50 AS SI
			ON	SI.[mapJobsID]	=	P.[mapJobsID]
			AND	SI.[CampusPersonsID]	=	P.[CampusPersonsID]
			-- AND		((ChangeFlag IS NULL) OR (ChangeFlag NOT IN ('I', 'U', 'P')))
			AND	(
					SI.[ChangeFlag] IS NULL OR 
					SI.[ChangeFlag] = 'S'
				)
			--		CampusPersonsID will be updated when Person record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		SI.[CampusPersonsID] IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		SI.[PersonsID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

