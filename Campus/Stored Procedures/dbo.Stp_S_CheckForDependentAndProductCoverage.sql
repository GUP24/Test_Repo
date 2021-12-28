if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_S_CheckForDependentAndProductCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_S_CheckForDependentAndProductCoverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_S_CheckForDependentAndProductCoverage
@DependentsID int,
@StatusFlag int output
AS

/********************************************************************************
FOR:		Check Products for Dependents
CAMPUS VERSION: 6.6
DATE CREATED:	4/21/2005
AUTHOR: 	Subhash Darisipudi

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/
/* Test Code
Declare @DependentsID int
Declare @StatusFlag int

Set @DependentsID = 130
--select distinct DependentCheckFlag from products
--select * from eeDependentRelation
End Test Code*/

SET NOCOUNT ON

declare @tblProducts table(
	ProductsID int,
	tableID varchar(5))

--CY
insert into @tblProducts
select pc.ProductsID, 'pc' 
from Dependents D 
	INNER JOIN Persons P On P.PersonsID = D.PersonsID 
	INNER JOIN PersonCoverage pc ON p.PersonsID=pc.PersonsID
	INNER JOIN Options o ON pc.OptionsID=o.OptionsID
	INNER JOIN Products pr ON pc.ProductsID=pr.ProductsID
	INNER JOIN eeDependentRelation edr ON edr.eeDependentRelationID = D.eeDependentRelationID
where D.dependentsID = @DependentsID and D.IsBeneficiary in (2,3)
	AND o.OptoutFlag = 0 
	AND Pr.DependentCheckFlag = (CASE edr.RelationType 
					When 2 Then 
						Case 	When (pr.DependentCheckFlag = 1) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1 
						End
					When 3 Then 
						Case	When (pr.DependentCheckFlag = 4) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1
						End
					When 4 Then
						Case	When (pr.DependentCheckFlag = 2) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 3) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					When 5 Then 
						Case	When (pr.DependentCheckFlag = 5) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 8) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					End)

insert into @tblProducts
select pc.ProductsID, 'apc' 
from Dependents D 
	Inner Join Persons P On P.PersonsID = D.PersonsID 
	INNER JOIN AppPersonCoverage pc ON p.PersonsID=pc.PersonsID
	INNER JOIN Options o ON pc.OptionsID=o.OptionsID
	INNER JOIN Products pr ON pc.ProductsID=pr.ProductsID
	INNER JOIN eeDependentRelation edr ON edr.eeDependentRelationID = D.eeDependentRelationID
where D.dependentsid = @DependentsID and D.IsBeneficiary in (2,3)
	AND o.OptoutFlag = 0 
	AND Pr.DependentCheckFlag = (CASE edr.RelationType 
					When 2 Then 
						Case 	When (pr.DependentCheckFlag = 1) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1 
						End
					When 3 Then 
						Case	When (pr.DependentCheckFlag = 4) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1
						End
					When 4 Then
						Case	When (pr.DependentCheckFlag = 2) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 3) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					When 5 Then 
						Case	When (pr.DependentCheckFlag = 5) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 8) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					End)

insert into @tblProducts
select pc.ProductsID, 'ppc' 
from Dependents D 
	Inner Join Persons P On P.PersonsID = D.PersonsID 
	INNER JOIN PendingPersCoverage pc ON p.PersonsID=pc.PersonsID
	INNER JOIN Options o ON pc.OptionsID=o.OptionsID
	INNER JOIN Products pr ON pc.ProductsID=pr.ProductsID
	INNER JOIN eeDependentRelation edr ON edr.eeDependentRelationID = D.eeDependentRelationID
where D.dependentsid = @DependentsID and D.IsBeneficiary in (2,3)
	AND o.OptoutFlag = 0 
	AND Pr.DependentCheckFlag = (CASE edr.RelationType 
					When 2 Then 
						Case 	When (pr.DependentCheckFlag = 1) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1 
						End
					When 3 Then 
						Case	When (pr.DependentCheckFlag = 4) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1
						End
					When 4 Then
						Case	When (pr.DependentCheckFlag = 2) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 3) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					When 5 Then 
						Case	When (pr.DependentCheckFlag = 5) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 8) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					End)
--NY
insert into @tblProducts
select pc.ProductsID, 'nypc' 
from Dependents D 
	Inner Join Persons P On P.PersonsID = D.PersonsID 
	INNER JOIN NextYearPersonCoverage pc ON p.PersonsID=pc.PersonsID
	INNER JOIN NextYearOptions o ON pc.OptionsID=o.OptionsID
	INNER JOIN NextYearProducts pr ON pc.ProductsID=pr.ProductsID
	INNER JOIN eeDependentRelation edr ON edr.eeDependentRelationID = D.eeDependentRelationID
where D.dependentsid = @DependentsID and D.IsBeneficiary in (2,3)
	AND o.OptoutFlag = 0 
	AND Pr.DependentCheckFlag = (CASE edr.RelationType 
					When 2 Then 
						Case 	When (pr.DependentCheckFlag = 1) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1 
						End
					When 3 Then 
						Case	When (pr.DependentCheckFlag = 4) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1
						End
					When 4 Then
						Case	When (pr.DependentCheckFlag = 2) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 3) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					When 5 Then 
						Case	When (pr.DependentCheckFlag = 5) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 8) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					End)

insert into @tblProducts
select pc.ProductsID, 'nyppc' 
from Dependents D 
	Inner Join Persons P On P.PersonsID = D.PersonsID 
	INNER JOIN NextYearPendingPersCoverage pc ON p.PersonsID=pc.PersonsID
	INNER JOIN NextYearOptions o ON pc.OptionsID=o.OptionsID
	INNER JOIN NextYearProducts pr ON pc.ProductsID=pr.ProductsID
	INNER JOIN eeDependentRelation edr ON edr.eeDependentRelationID = D.eeDependentRelationID
where D.dependentsid = @DependentsID and D.IsBeneficiary in (2,3)
	AND o.OptoutFlag = 0 
	AND Pr.DependentCheckFlag = (CASE edr.RelationType 
					When 2 Then 
						Case 	When (pr.DependentCheckFlag = 1) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1 
						End
					When 3 Then 
						Case	When (pr.DependentCheckFlag = 4) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 6) Then pr.DependentCheckFlag
							Else -1
						End
					When 4 Then
						Case	When (pr.DependentCheckFlag = 2) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 3) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					When 5 Then 
						Case	When (pr.DependentCheckFlag = 5) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 7) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 8) Then pr.DependentCheckFlag
							When (pr.DependentCheckFlag = 9) Then pr.DependentCheckFlag
							Else -1
						End
					End)


If (select count(*) from @tblProducts) > 0
	set @StatusFlag = 20
else
	set @StatusFlag = 0

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
