if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_Enroller]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_Enroller]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_S_Enroller
	@AdministrationID int,
	@PersonsID int

AS
/********************************************************************************
FOR:		stp_S_Enroller
VERSION: 1.0
DATE CREATED:	3/20/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Return the enroller information for plane.biz Exchange

DATE		MODIFIED BY	DESCRIPTION
7/27/2006	Subhash		6083 - Pass AgentMasterKey(=plane.biz username) value to plane.biz
***********************************************************************************/

SET NOCOUNT ON

SELECT	a.FirstName, 
	a.LastName,
	a.MiddleName,
	a.AgentMasterKey as UserName,
	p.City,
	p.State,
	a.eeAdminRoleGroupID
FROM	Administration a
	INNER JOIN Employers e on a.GroupEmployerID = e.GroupEmployerID
	INNER JOIN Persons p on e.EmployersID = p.EmployersID
WHERE	p.PersonsID = @PersonsID
	AND a.AdministrationID = @AdministrationID
	AND a.eeAdminRoleGroupID = 4
	AND (a.TerminationDate IS NULL OR a.TerminationDate > getdate())

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO