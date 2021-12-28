SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ConfigureNavigation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ConfigureNavigation]
GO
Create Procedure stp_S_ConfigureNavigation
	@LogonID int 
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 11/19/2002
	Created By		: Yogesh P
	Description		: This Procedure validates the User and returns the list of Functions\Steps and features that he can access in Configure

	Modification Date	: 11/22/2002
	Modified By		: Yogesh P
	Description		: This Procedure will return only the functions that are accessible for the User
**/

BEGIN
	
	Select fu.CNFFunctionalityID as FunctionID,fu.CNFFunctionalityDescription as FunctionName,fu.CNFDisplayOrder as FunctionDisplayOrder,
	Case fu.CNFFunctionalityID when 1 then 0 when 2 then 1 when 3 then 1 when 4 then 1 when 5 then 0 when 6 then 0 End as ConfigStatus,
	CNFDefaultFlag as DefaultFlag, CNFLevelOrder as LevelOrder
	from CNF_Functionality_SYS fu INNER JOIN CNF_RoleFunctionality_SYS rf on fu.CNFFunctionalityID = rf.CNFFunctionalityID 
	INNER JOIN (CNF_LogonRoles lr INNER JOIN CNF_Logon l ON lr.CNFLogonID = l.CNFLogonID and l.CNFLogonID = ltrim(@LogonID)) ON rf.CNFRolesID = lr.CNFRolesID
	order by LevelOrder,FunctionDisplayOrder
	
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ConfigureNavigation to configuser
GO
 
