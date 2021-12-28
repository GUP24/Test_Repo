if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PIEmployersGUID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PIEmployersGUID]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_S_PIEmployersGUID
	@EmployersID int,
	@ProductsID int,
	@EventsID int

AS
/********************************************************************************
FOR:		stp_S_PIEmployersGUID
VERSION: 1.0
DATE CREATED:	3/21/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Return 3rd parties GUID as defined on their system

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

SELECT 	pi_Third_Party_Unique_ID 
FROM 	exg_Third_Party_Info i
	INNER JOIN exg_Third_Party_Application_Info a ON i.pi_Third_Party_ID = a.pi_Third_Party_ID
	INNER JOIN exg_Column_Map m on a.pi_Third_Party_Application_ID = m.pi_Third_Party_Application_ID
WHERE	i.pi_Campus_Employers_ID = @EmployersID
	AND m.ee_Column_ID = CASE When @EventsID in (2,31) Then 7 Else 4 End
	AND m.pi_Campus_Value = @ProductsID
GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO