SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonInfoValue    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonInfoValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonInfoValue]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonInfoValue]
							@intMapEmpID	int,
							@intMapJobID	int


/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonsInfoValue table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/19/2002
			Hung Bui	Modified	03/20/2003
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			Thuy Bui				02/28/2005	Added 'R' for Rehire
			R. Collins	Modified	06/26/2006	TD #1379
			Corrected join using PIV.[CampusPersonsID] = P.[CampusPersonsID] instead of PIV.[PersonsID] = P.[PersonsID] 
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	Distinct PIV.*
FROM	Persons50 AS P
		INNER JOIN PersonInfoValue50 AS PIV
			ON 	PIV.[mapJobsID]		= 	P.[mapJobsID]
			-- TD #1379
			AND	PIV.[CampusPersonsID]	= 	P.[CampusPersonsID]
			AND		(
						PIV.[ChangeFlag] IS NULL OR 
						PIV.[ChangeFlag] IN ('R', 'S')
					)
			--		CampusPersonsID will be updated when PersonsID record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		PIV.[CampusPersonsID] IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		PIV.[PersonsID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

