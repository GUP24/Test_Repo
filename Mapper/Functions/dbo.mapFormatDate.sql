Create Function [stage].[mapFormatDate] (@DateHolder VarChar(1000),@dDate DateTime)

/******************************************************************
Purpose :   This Proc will return a Date Value based on a format string
			

Inputs  :   @DateHolder
			@dDate
		
Returns :   @DateHolder

Authors	:	Sean Macklin		21-Jul-2017

History:	

Notes:		
*******************************************************************/

Returns VarChar(1000)

Begin


	Set @DateHolder = Replace (@DateHolder,'dd', Right ('00' + Cast (Day(@dDate) As VarChar(2)),2))
	Set	@DateHolder = Replace (@DateHolder,'mmmm', Datename (mm,@dDate))
	Set	@DateHolder = Replace (@DateHolder,'mmm', Left (Datename (mm,@dDate),3))
	Set	@DateHolder = Replace (@DateHolder,'mm', Right ('00' + Cast (Month(@dDate) As VarChar(2)),2))
	Set	@DateHolder = Replace (@DateHolder,'yyyy', Cast (Year(@dDate) As VarChar(4)))
	Set	@DateHolder = Replace (@DateHolder,'yy', Right (Cast (Year(@dDate) As VarChar(4)),2))

	Return @DateHolder
End
Go

Exec dba.UDFStageToDbo
Go
