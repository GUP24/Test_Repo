SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonOrgDateValue    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonOrgDateValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonOrgDateValue]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonOrgDateValue]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper Persons table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/19/2002
			Hung Bui	Modified	08/20/2003
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			Thuy Bui				02/28/2005	Added 'R' for Rehire
			R. Collins	Modified	06/26/2006	
			Corrected join using OD.[CampusPersonsID] = P.[CampusPersonsID] instead of OD.[PersonsID] = P.[PersonsID]
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	Distinct OD.*
FROM	Persons50 AS P
		INNER JOIN PersonOrgDateValue50 AS OD
			ON	OD.[mapJobsID]	=	P.[mapJobsID]
			AND	OD.[CampusPersonsID]	=	P.[CampusPersonsID]
			AND	(
					OD.[ChangeFlag] IS NULL OR 
					OD.[ChangeFlag] IN ('R', 'S')
				)
			--		CampusPersonsID will be updated when Person record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		OD.[CampusPersonsID] IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		OD.[PersonsID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

