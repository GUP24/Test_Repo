SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonOrgValue    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonOrgValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonOrgValue]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonOrgValue]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper Persons table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/19/2002
			Hung Bui	Modified	03/14/2003	5.0
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			Thuy Bui				02/28/2005	Added 'R' for Rehire
			R. Collins	Modified	06/26/2006	
			Corrected join using OV.[CampusPersonsID] = P.[CampusPersonsID] instead of OV.[PersonsID] = P.[PersonsID]
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	Distinct OV.*
FROM	Persons50 AS P
		INNER JOIN PersonOrgValue50 AS OV
			ON	OV.[mapJobsID]	=	P.[mapJobsID]
			AND	OV.[CampusPersonsID]	=	P.[CampusPersonsID]
			AND	(
					OV.[ChangeFlag] IS NULL OR 
					OV.[ChangeFlag] IN ('R', 'S')
				)
			--		CampusPersonsID will be updated when Person record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		OV.[CampusPersonsID] IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		OV.[PersonsID]


RETURN







GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

