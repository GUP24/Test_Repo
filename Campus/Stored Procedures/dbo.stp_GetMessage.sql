
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetMessage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetMessage
@intEmployersID int,
@inteeAspPageID int,
@inteeAspSectionID int,
@inteeFeaturesID int,
@intProductsID int,
@intPersAdminFlag int
AS

/********************************************************************************
FOR:		Returns the Employers Customize Message if exists or returns system default
CAMPUS VERSION: [6.0]
DATE CREATED:	[10/14/2004]
AUTHOR: 	[Subhash]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

/* Test code
Declare @intEmployersID int
Declare @inteeAspPageID int
Declare @inteeAspSectionID int
Declare @inteeFeaturesID int
Declare @intProductsID int
Declare @intPersAdminFlag int

Set @intEmployersID = 1
Set @inteeAspPageID = 1
Set @inteeAspSectionID = 1
Set @inteeFeaturesID = 18
Set @intProductsID = 0
Set @intPersAdminFlag = 0
End Test Code*/ 

SET NOCOUNT ON

if exists(Select * from EmployersCustomizeMessage where employersID = @intEmployersID and eeAspPageID = @inteeAspPageID 
		and eeAspSectionID = @inteeAspSectionID and eeFeaturesID = @inteeFeaturesID and ProductsID = @intProductsID)
	begin
		Select 	* 
		from 	EmployersCustomizeMessage 
		where 	employersID = @intEmployersID 
			and eeAspPageID = @inteeAspPageID 
			and eeAspSectionID = @inteeAspSectionID 
			and eeFeaturesID = @inteeFeaturesID 
			and ProductsID = @intProductsID
	end
else
	begin
		Select 	* 
		from 	eeDefaultMessage 
		where 	eeAspPageID = @inteeAspPageID 
			and eeAspSectionID = @inteeAspSectionID 
			and eeFeaturesID = @inteeFeaturesID 
			and ProductTypeID = (Select Case
						When @intProductsID = 0 Then 0
						Else 
							(Select eeProductTypeID 
							from Products where ProductsID = @intProductsID and EmployersID = @intEmployersID)
						End)
	end

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

