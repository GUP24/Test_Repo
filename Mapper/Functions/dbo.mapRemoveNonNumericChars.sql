Create Function [stage].[mapRemoveNonNumericChars] (@strIn VarChar(1000)) Returns VarChar(1000)

/******************************************************************
Purpose :   This Proc will strip non-numeric fields from a string. 
			

Inputs  :   @strIn
		
Returns :   @NumDays

Authors	:	Sean Macklin		17-May-2013
History:	

Notes:		
*******************************************************************/
As Begin
	Declare @KeepValues as varchar(50) = '%[^0-9]%'
	While PatIndex(@KeepValues, @strIn) > 0
		Set @strIn = Stuff(@strIn, PatIndex(@KeepValues, @strIn), 1, '')

	Return @strIn
End
Go

Exec dba.UDFStageToDbo
Go
